//! A part without a source table that asks for its own `CurrPage.Update` while an action or a control's OnValidate of its
//! top-level host runs: a procedure the host's action, its control's OnValidate or a row trigger rerun after the action calls
//! (al-runner issues 10340 and 10372). The part has no Rec, so `keep_part_view` keeps no view for it and sends it here. On
//! BC the Update runs no trigger of the part or the host, and the part shows the globals its procedure set; a part's
//! OnAfterGetCurrRecord runs once after the action, as after any action (corpus testpage/parts/NoSrcPartOwnUpdate.al
//! PartWithAGCR_ActionPartUpdateFalse_AGCROnceAfterAction). An ask during the open or a host move never reaches this gate.
//!
//! Served under assumption `sourceless-part-own-update`, two ways (`no_source_part_own_update`):
//! - the pages of a measured cell, line for line as `pinned_body.rs` renders them, on the routes and asks measured on those
//!   pages (`cells`): the probe of corpus PR 1980, testpage/parts/NoSrcPartOwnUpdate.al (codeunit 62470 "TP NSU Own Update
//!   Tests") with its pages in NoSrcPartOwnUpdatePages.al, and the reporter's repro of issue 10340, whose evidence is the
//!   reporter's run on a Business Central container (the issue's bc-container.txt). Name slots of the reporter's cell:
//!   `«T»` the host's table, `«P»` the part page. A control's OnValidate is served only this way;
//! - an action's ask on other pages, in the shape the cells of corpus PRs 1980, 2427, 2512 and 2658 agree on
//!   (`measured_shape`).
//!
//! The probe's hidden part (cell 13) never reaches this gate: `keep_part_view` returns before it. Entry point:
//! `Session::no_source_part_own_update` (by `keep_part_view`).

use super::code_close_veto::TriggerKind;
use super::page_run_close::PageRunCall::{self, StaticWithRecord, StaticWithoutRecord, VariableRunOnly};
use super::pinned_body::{
    Callees, Names, callees_with_calls_are, object_code_reads_as, page_reads_as, subscribers_are, table_is,
};
use super::*;
use al_ir::{LinkEntry, PartLink};

/// The probe the refusals name.
const PROBE: &str = "testpage/parts/NoSrcPartOwnUpdate.al";

const APP: &str = "ApplicationArea = All";
const USAGE: &str = "UsageCategory = None";
const UNIVERSAL: &str = "SourceTable = \"ALT Universal\"";

/// A host's repeater with its row number, on the List and Worksheet hosts.
const ROWS: [&str; 2] = [
    "repeater Rows in - {}",
    "field RowNo in Rows = Entry No. {applicationarea=All}",
];

/// A host's group with its row number, on the Card, Document, ListPlus and PageType-less hosts.
const GENERAL: [&str; 2] = [
    "group General in - {}",
    "field RowNo in General = Entry No. {applicationarea=All}",
];

/// The group of a host over no table, a field over a page variable in place of the row number.
const NO_SOURCE_GENERAL: [&str; 2] = [
    "group General in - {}",
    "field HostNote in General = var HostNote: Text {applicationarea=All}",
];

/// The code of a host over no table.
const HOST_NOTE: &[&str] = &["var HostNote: Text"];

/// The code of a page that logs.
const LOG: &[&str] = &["var Log: Codeunit \"TP NSU Log\""];

/// The one procedure of codeunit 62468 "TP NSU Log" a page calls (NoSrcPartOwnUpdatePages.al:1268).
const LOG_ADD: &str = "\"TP NSU Log\".Add: begin Entries := (Entries + (Entry + ';')); end";

/// The host's FactBox over page 62450 "TP NSU Msg Part".
const MSG_PART: &str = "factbox part MessagePart in - page TP NSU Msg Part {applicationarea=All}";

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

/// `SHOW_MSG` of a host over no table, which hands a constant.
const HOST_SHOW_MSG: [&str; 3] = [
    SHOW_MSG[0],
    "  trigger onaction: begin CurrPage.MessagePart.SetMessage('Hello from the host'); end",
    SHOW_MSG[2],
];

/// The head of a CardPart that is not editable.
const CARD_PART: [&str; 4] = ["PageType = CardPart", "Editable = false", APP, USAGE];

/// The part's field over its page variable.
const MSG_FIELD: &str = "field MsgText in - = var MessageText: Text {applicationarea=All; caption='Message Text'}";

/// The part's procedure that sets its variable and asks for its own Update(false).
const SET_MESSAGE: &str =
    "procedure SetMessage(NewMessage: Text): begin MessageText := NewMessage; CurrPage.Update(false); end";

/// The code of a part with `SET_MESSAGE` only.
const SET_MESSAGE_CODE: &[&str] = &["var MessageText: Text", SET_MESSAGE];

/// The code of page 62450 "TP NSU Msg Part" (NoSrcPartOwnUpdatePages.al:15): `SET_MESSAGE` and the same with Update(true),
/// Update() and no Update.
const MSG_PART_CODE: &[&str] = &[
    "var MessageText: Text",
    SET_MESSAGE,
    "procedure SetMessageSaved(NewMessage: Text): begin MessageText := NewMessage; CurrPage.Update(true); end",
    "procedure SetMessageBare(NewMessage: Text): begin MessageText := NewMessage; CurrPage.Update(); end",
    "procedure SetMessageQuiet(NewMessage: Text): begin MessageText := NewMessage; end",
];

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

/// The body of a subscriber to OnAfterGetCurrRecordEvent of a part (NoSrcPartOwnUpdatePages.al:1296 codeunit 62469 "TP NSU
/// Part Subs").
const PART_SUBSCRIBER: &str = "var Log: Codeunit \"TP NSU Log\"; begin Log.Add('SubAGCR'); end";

/// The reporter's host, page 50100 "Repro Row List" of issue 10340 (the issue's Repro.al:44-85).
const REPORTER_HOST: [&str; 10] = [
    "PageType = List",
    "SourceTable = \"«T»\"",
    USAGE,
    "repeater Rows in - {}",
    "field No. in Rows = No. {applicationarea=All}",
    "field Message in Rows = Message {applicationarea=All}",
    "factbox part MessagePart in - page «P» {applicationarea=All}",
    "action ShowMessage in - {applicationarea=All; caption='Show Message'}",
    "  trigger onaction: begin CurrPage.MessagePart.SetMessage(Rec.\"Message\"); end",
    "area Processing: ShowMessage",
];

/// The reporter's part, page 50101 "Repro Message Part" (Repro.al:17-42).
const REPORTER_PART: [&str; 3] = [
    "PageType = CardPart",
    "Editable = false",
    "field MessageText in - = var MessageText: Text {applicationarea=All; caption='Message Text'}",
];

/// The reporter's table, table 50100 "Repro Row" (Repro.al:1-15).
const REPORTER_TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Message\": Text[100]",
    "key \"No.\" {Clustered=true}",
];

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

/// What asked for the part's Update.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Ask {
    /// The host action of this control name.
    Action(&'static str),
    /// The OnValidate of a host control: a cell's host lines hold at most one.
    Validate,
}

/// The table a cell's host reads.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Table {
    /// `REPORTER_TABLE`.
    Reporter,
    /// The corpus fixture table "ALT Universal" (`Session::universal_fixture_code`).
    Universal,
    /// None: the host is over no table.
    None,
}

/// A measured cell: the host's page lines and code lines, its part pages in control order (page lines, code lines), its
/// table, the one subscriber of a page of the cell (its position among the host, 0, and its parts, 1 on, and its body), and
/// the routes and asks the cell measures.
struct Cell {
    host: Vec<&'static str>,
    host_code: &'static [&'static str],
    parts: Vec<(Vec<&'static str>, &'static [&'static str])>,
    table: Table,
    subscriber: Option<(usize, &'static str)>,
    runs: &'static [(Route, Ask)],
}

/// The one ask of a cell whose host opened with OpenView and has `SHOW_MSG`.
const VIEW_SHOW_MSG: &[(Route, Ask)] = &[(Route::View, Ask::Action("ShowMsg"))];

/// The routes and asks of page 62451 "TP NSU Row List" (NoSrcPartOwnUpdatePages.al:62).
const ROW_LIST_RUNS: &[(Route, Ask)] = &[
    // NoSrcPartOwnUpdate.al:112 ListHost_ActionPartUpdateFalse_PartShowsText, :246 _NextKeepsTextUntilNextAction, :277
    // ListHost_ActionPartUpdateFalseTwice_PartShowsText.
    (Route::View, Ask::Action("ShowMsg")),
    // :134 ListHost_ActionPartUpdateTrue_PartShowsText.
    (Route::View, Ask::Action("ShowMsgSaved")),
    // :156 ListHost_ActionPartUpdateNoArg_PartShowsText.
    (Route::View, Ask::Action("ShowMsgBare")),
    // :373 ListHost_ActionPartUpdateThenError_PartKeepsText.
    (Route::View, Ask::Action("ShowMsgThenError")),
    // :657 ListHost_ActionPartThenHostUpdateFalse_PartShowsText.
    (Route::View, Ask::Action("ShowMsgHostUpdate")),
    // :200 ListHostOpenEdit_ActionPartUpdateFalse_PartShowsText, :337 ListHostDirtyRow_ActionPartUpdateFalse_InvokeStoresHostRow.
    (Route::Edit, Ask::Action("ShowMsg")),
    // :302 ListHostDirtyRow_ActionPartUpdateTrue_InvokeStoresHostRow: the host row is stored before the action
    // (`save_before_action`), so the part's Update(true) has no row to save, as on OpenView (:134).
    (Route::Edit, Ask::Action("ShowMsgSaved")),
    // :222 ListHost_FieldValidatePartUpdateFalse_PartShowsTypedNote: control Note's OnValidate.
    (Route::Edit, Ask::Validate),
    // :973 ListHostOpenNew_ActionPartUpdateFalse_PartShowsBlankText.
    (Route::New, Ask::Action("ShowMsg")),
    // :815 TrappedListHost_ActionPartUpdateFalse_PartShowsText.
    (Route::Trapped(StaticWithoutRecord), Ask::Action("ShowMsg")),
    // :839 TrappedRecordListHost_ActionPartUpdateFalse_PartShowsRecordText.
    (Route::Trapped(StaticWithRecord), Ask::Action("ShowMsg")),
    // :1060 TrappedPageVarListHost_ActionPartUpdateFalse_PartShowsText.
    (Route::Trapped(VariableRunOnly), Ask::Action("ShowMsg")),
    // :995 ModalListHost_ActionPartUpdateFalse_PartShowsText.
    (Route::Modal, Ask::Action("ShowMsg")),
];

/// A host over "ALT Universal" of page type line `page_type` (none when empty), with `layout`, part control `part` and
/// `actions`.
fn host(
    page_type: &'static str,
    layout: &[&'static str],
    part: &'static str,
    actions: &[&'static str],
) -> Vec<&'static str> {
    let head: &[&str] = if page_type.is_empty() {
        &[UNIVERSAL, APP, USAGE]
    } else {
        &[page_type, UNIVERSAL, APP, USAGE]
    };
    [head, layout, &[part], actions].concat()
}

/// A host over no table of page type line `page_type` (none when empty), with page 62450 "TP NSU Msg Part".
fn no_source_host(page_type: &'static str) -> Vec<&'static str> {
    let head: &[&str] = if page_type.is_empty() {
        &[APP, USAGE]
    } else {
        &[page_type, APP, USAGE]
    };
    [head, &NO_SOURCE_GENERAL, &[MSG_PART], &HOST_SHOW_MSG].concat()
}

/// A cell over "ALT Universal" with one part and no subscriber, measured with OpenView and `SHOW_MSG`.
fn plain(host: Vec<&'static str>, part: Vec<&'static str>, part_code: &'static [&'static str]) -> Cell {
    Cell {
        host,
        host_code: &[],
        parts: vec![(part, part_code)],
        table: Table::Universal,
        subscriber: None,
        runs: VIEW_SHOW_MSG,
    }
}

/// The measured cells.
fn cells() -> Vec<Cell> {
    let msg_part = || [&CARD_PART[..], &[MSG_FIELD]].concat();
    let logged_part = |trigger: &[&'static str]| [&CARD_PART[..], &[LOGGED_MSG_FIELD], trigger].concat();
    let logged_host = |part: &'static str| Cell {
        host: host("PageType = List", &ROWS, part, &LOGGED_SHOW_MSG),
        host_code: LOG,
        ..plain(Vec::new(), Vec::new(), &[])
    };
    let list = |part: &'static str| host("PageType = List", &ROWS, part, &SHOW_MSG);
    let no_source = |page_type| Cell {
        host_code: HOST_NOTE,
        table: Table::None,
        ..plain(no_source_host(page_type), msg_part(), MSG_PART_CODE)
    };
    // Page 62451 "TP NSU Row List" (NoSrcPartOwnUpdatePages.al:62), with every action of the probe's List.
    let row_list = [
        &["PageType = List", UNIVERSAL, APP, USAGE][..],
        &ROWS,
        &[
            "field HostMessage in Rows = Text Field {applicationarea=All}",
            "field Note in Rows = var NoteText: Text {applicationarea=All}",
            "  trigger onvalidate: begin CurrPage.MessagePart.SetMessage(NoteText); end",
            MSG_PART,
            SHOW_MSG[0],
            SHOW_MSG[1],
        ],
        &[
            "action ShowMsgSaved in - {applicationarea=All}",
            "  trigger onaction: begin CurrPage.MessagePart.SetMessageSaved(Rec.\"Text Field\"); end",
            "action ShowMsgBare in - {applicationarea=All}",
            "  trigger onaction: begin CurrPage.MessagePart.SetMessageBare(Rec.\"Text Field\"); end",
            "action ShowMsgQuiet in - {applicationarea=All}",
            "  trigger onaction: begin CurrPage.MessagePart.SetMessageQuiet(Rec.\"Text Field\"); end",
            "action ShowMsgThenError in - {applicationarea=All}",
            "  trigger onaction: begin CurrPage.MessagePart.SetMessage(Rec.\"Text Field\"); Error('NSU stopped after the \
             part update'); end",
            "action ShowMsgHostUpdate in - {applicationarea=All}",
            "  trigger onaction: begin CurrPage.MessagePart.SetMessage(Rec.\"Text Field\"); CurrPage.Update(false); end",
            "area Processing: ShowMsg, ShowMsgSaved, ShowMsgBare, ShowMsgQuiet, ShowMsgThenError, ShowMsgHostUpdate",
        ],
    ]
    .concat();
    let host_message = |group: &str| {
        if group == "Rows" {
            "field HostMessage in Rows = Text Field {applicationarea=All}"
        } else {
            "field HostMessage in General = Text Field {applicationarea=All}"
        }
    };
    // Page 62466 "TP NSU Logged Card" (NoSrcPartOwnUpdatePages.al:699) over page 62457 "TP NSU Linked Part" (:357).
    let logged_card = [
        &["PageType = Card", UNIVERSAL, APP, USAGE][..],
        &GENERAL,
        &[
            host_message("General"),
            "part Linked in - page TP NSU Linked Part link Entry No. = field(Entry No.) {applicationarea=All; \
             subpagelink=\"Entry No.\" = field(\"Entry No.\")}",
            MSG_PART,
        ],
        &LOGGED_SHOW_MSG,
        &[
            "trigger onaftergetcurrrecord: begin Log.Add('HostAGCR'); end",
            "trigger onaftergetrecord: begin Log.Add('HostAGR'); end",
        ],
    ]
    .concat();
    let linked_part = vec![
        "PageType = ListPart",
        UNIVERSAL,
        "Editable = false",
        APP,
        USAGE,
        "repeater Rows in - {}",
        "field LinkedNo in Rows = Entry No. {applicationarea=All}",
        "field LinkedMessage in Rows = Text Field {applicationarea=All}",
        "trigger onaftergetrecord: begin Log.Add('LinkedAGR'); end",
    ];
    vec![
        // The reporter's repro of issue 10340, run with OpenView and its one action.
        Cell {
            host: REPORTER_HOST.to_vec(),
            parts: vec![(REPORTER_PART.to_vec(), SET_MESSAGE_CODE)],
            table: Table::Reporter,
            runs: &[(Route::View, Ask::Action("ShowMessage"))],
            ..plain(Vec::new(), Vec::new(), &[])
        },
        Cell {
            host: row_list,
            host_code: &["var NoteText: Text"],
            runs: ROW_LIST_RUNS,
            ..plain(Vec::new(), msg_part(), MSG_PART_CODE)
        },
        // Page 62456 "TP NSU Plain Card" (:316): NoSrcPartOwnUpdate.al:395 CardHostNoTrigger_ActionPartUpdateFalse_PartShowsText.
        plain(
            host(
                "PageType = Card",
                &[GENERAL[0], GENERAL[1], host_message("General")],
                MSG_PART,
                &SHOW_MSG,
            ),
            msg_part(),
            MSG_PART_CODE,
        ),
        // :417 CardHostLogged_ActionPartUpdateFalse_HostRowTriggersOnlyAroundAction.
        Cell {
            host: logged_card,
            host_code: LOG,
            parts: vec![(linked_part, LOG), (msg_part(), MSG_PART_CODE)],
            ..plain(Vec::new(), Vec::new(), &[])
        },
        // Page 62452 "TP NSU Content List" (:162), the part in the Content area: :459
        // ListHostContentPart_ActionPartUpdateFalse_PartShowsText.
        plain(
            host(
                "PageType = List",
                &[ROWS[0], ROWS[1], host_message("Rows")],
                "part MessagePart in - page TP NSU Msg Part {applicationarea=All}",
                &SHOW_MSG,
            ),
            msg_part(),
            MSG_PART_CODE,
        ),
        // Page 62455 "TP NSU ListPart Host" (:275) over page 62454 "TP NSU Msg ListPart" (:245): :513
        // ListHostSourcelessListPart_ActionPartUpdateFalse_PartShowsText.
        plain(
            host(
                "PageType = List",
                &[ROWS[0], ROWS[1], host_message("Rows")],
                "factbox part MessagePart in - page TP NSU Msg ListPart {applicationarea=All}",
                &SHOW_MSG,
            ),
            [&["PageType = ListPart"][..], &CARD_PART[1..], &[MSG_FIELD]].concat(),
            SET_MESSAGE_CODE,
        ),
        // Page 62462 "TP NSU AGCR Host" (:518) over page 62458 "TP NSU AGCR Part" (:387): :535
        // PartWithAGCR_ActionPartUpdateFalse_AGCROnceAfterAction.
        Cell {
            parts: vec![(logged_part(&[PART_AGCR]), LOGGED_PART_CODE)],
            ..logged_host("factbox part MessagePart in - page TP NSU AGCR Part {applicationarea=All}")
        },
        // Page 62463 "TP NSU AGR Host" (:563) over page 62459 "TP NSU AGR Part" (:421): :561
        // PartWithAGR_ActionPartUpdateFalse_AGRNeverRuns.
        Cell {
            parts: vec![(
                logged_part(&["trigger onaftergetrecord: begin Log.Add('PartAGR'); end"]),
                LOGGED_PART_CODE,
            )],
            ..logged_host("factbox part MessagePart in - page TP NSU AGR Part {applicationarea=All}")
        },
        // Page 62464 "TP NSU Sub Host" (:608) over page 62460 "TP NSU Sub Part" (:455) and its subscriber: :587
        // PartWithAGCRSubscriber_ActionPartUpdateFalse_EventOnceAfterAction.
        Cell {
            parts: vec![(logged_part(&[]), LOGGED_PART_CODE)],
            subscriber: Some((1, PART_SUBSCRIBER)),
            ..logged_host("factbox part MessagePart in - page TP NSU Sub Part {applicationarea=All}")
        },
        // Page 62465 "TP NSU Both Host" (:653) over page 62461 "TP NSU Both Part" (:484) and its subscriber: :613
        // PartWithAGCRAndSubscriber_ActionPartUpdateFalse_BothOnceAfterAction.
        Cell {
            parts: vec![(logged_part(&[PART_AGCR]), LOGGED_PART_CODE)],
            subscriber: Some((1, PART_SUBSCRIBER)),
            ..logged_host("factbox part MessagePart in - page TP NSU Both Part {applicationarea=All}")
        },
        // Page 62479 "TP NSU Host Sub List" (:1091) and the subscriber of its event (:1314): :865
        // HostSubscriberListHost_ActionPartUpdateFalse_HostEventOnceAfterAction.
        Cell {
            parts: vec![(msg_part(), MSG_PART_CODE)],
            subscriber: Some((0, "var Log: Codeunit \"TP NSU Log\"; begin Log.Add('HostSubAGCR'); end")),
            ..logged_host(MSG_PART)
        },
        // Page 62471 "TP NSU Propagate List" (:802), the part control with UpdatePropagation = Both: :679
        // PropagateBothListHost_ActionPartUpdateFalse_PartShowsText.
        plain(
            list("factbox part MessagePart in - page TP NSU Msg Part {applicationarea=All; updatepropagation=Both}"),
            msg_part(),
            MSG_PART_CODE,
        ),
        // Page 62475 "TP NSU Editable Host" (:931) over page 62474 "TP NSU Editable Part" (:902), editable: :727
        // EditablePartListHost_ActionPartUpdateFalse_PartShowsText.
        plain(
            list("factbox part MessagePart in - page TP NSU Editable Part {applicationarea=All}"),
            ["PageType = CardPart", APP, USAGE, MSG_FIELD].to_vec(),
            SET_MESSAGE_CODE,
        ),
        // Page 62476 "TP NSU Doc Host" (:971): :749 DocHost_ActionPartUpdateFalse_PartShowsText.
        plain(
            host("PageType = Document", &GENERAL, MSG_PART, &SHOW_MSG),
            msg_part(),
            MSG_PART_CODE,
        ),
        // Page 62477 "TP NSU ListPlus Host" (:1011): :771 ListPlusHost_ActionPartUpdateFalse_PartShowsText.
        plain(
            host("PageType = ListPlus", &GENERAL, MSG_PART, &SHOW_MSG),
            msg_part(),
            MSG_PART_CODE,
        ),
        // Page 62478 "TP NSU Worksheet Host" (:1051): :793 WorksheetHost_ActionPartUpdateFalse_PartShowsText.
        plain(
            host("PageType = Worksheet", &ROWS, MSG_PART, &SHOW_MSG),
            msg_part(),
            MSG_PART_CODE,
        ),
        // Page 62484 "TP NSU Blank Host" (:1324), no PageType: :933 NoPageTypeHost_ActionPartUpdateFalse_PartShowsText.
        plain(host("", &GENERAL, MSG_PART, &SHOW_MSG), msg_part(), MSG_PART_CODE),
        // Page 62467 "TP NSU NoSrc Card" (:760): :639 NoSrcCardHost_ActionPartUpdateFalse_PartShowsText.
        no_source("PageType = Card"),
        // Page 62480 "TP NSU NoSrc List" (:1136): :890 NoSrcListHost_ActionPartUpdateFalse_PartShowsText.
        no_source("PageType = List"),
        // Page 62485 "TP NSU NoSrc Blank Host" (:1363): :955 NoSrcNoPageTypeHost_ActionPartUpdateFalse_PartShowsText.
        no_source(""),
    ]
}

/// The routes on which an action's ask is measured on a host of page type `page_type` (lower case, empty when the page
/// states none), over a table or not.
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
        // CardHostNoTrigger (View) and the Card_* cells.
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

/// The routes on which `measured_shape` serves a host of page type `page_type` with row triggers of its own or of other
/// parts (the Sib_* cells): the Document's OpenEdit and OpenView, the Card's OpenEdit. Not a trapped Page.Run: after the
/// action this runner reruns the host's OnAfterGetRecord fewer times than BC (Sib_All_AGCR_UpdFalse_Trap).
fn triggered_routes(page_type: &str) -> &'static [Route] {
    use Route::{Edit, View};
    match page_type {
        "document" => &[View, Edit],
        "card" => &[Edit],
        _ => &[],
    }
}

/// The row and find triggers of a part that `measured_shape` reads.
const ROW_TRIGGERS: [&str; 4] = [
    "onaftergetcurrrecord",
    "onaftergetrecord",
    "onfindrecord",
    "onnextrecord",
];

/// Which row triggers the host's other parts have.
#[derive(Default)]
struct OtherTriggers {
    after_get_record: bool,
    after_get_curr_record: bool,
}

/// A SubPageLink with a `field()` entry, every other entry `field()` or, on a FactBox (`in_factbox`), `const()`: the Sib_*
/// cells measure no other form.
fn measured_link(link: &PartLink, in_factbox: bool) -> bool {
    link.entries.iter().any(|e| matches!(e, LinkEntry::Field(..)))
        && link.view.is_none()
        && link.provider.is_none()
        && link.entries.iter().enumerate().all(|(at, entry)| match entry {
            LinkEntry::Field(..) => true,
            LinkEntry::Filter(..) => in_factbox && link.consts.contains(&at),
            LinkEntry::FieldFilter(..) => false,
        })
}

/// What asked for the part's Update now: the action of `name`, or a host control's OnValidate.
enum Asked {
    Action(String),
    Validate,
}

impl Ask {
    fn is(self, asked: &Asked) -> bool {
        match (self, asked) {
            (Ask::Action(want), Asked::Action(name)) => want == name,
            (Ask::Validate, Asked::Validate) => true,
            _ => false,
        }
    }
}

impl Session {
    /// `CurrPage.Update` of part `part` over no table, asked from an action or a control's OnValidate of its host `host` (see
    /// the module): served when the pages are a measured cell's and the route and the ask are measured on them; refused
    /// otherwise.
    pub(in crate::pages) fn no_source_part_own_update(&mut self, part: &St, host: &St) -> Result<(), Signal> {
        let route = Self::no_source_part_route(host);
        let asked = self.no_source_part_asked(host);
        let cell = match (route, &asked, self.no_source_part_cell(part, host)) {
            (Some(route), Some(asked), Some(runs)) => runs.iter().any(|&(r, ask)| r == route && ask.is(asked)),
            _ => false,
        };
        let shape = matches!(asked, Some(Asked::Action(_)))
            && route.is_some_and(|route| self.measured_shape(part, host, route));
        if !cell && !shape {
            return unsupported(format!(
                "CurrPage.Update of a part without a source table, asked from its host, in a shape no cell of {PROBE} or \
                 the reporter's repro measures (al-runner issue 10372)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate);
        Ok(())
    }

    /// Whether an action's ask of `part` on `host`, opened on `route`, is in the shape the cells agree on, whatever the
    /// pages' code is:
    /// - a CardPart with no parts of its own and no row or find trigger or subscriber (such a part is served only as a
    ///   measured cell's pages);
    /// - the other parts below the host as `other_parts` reads them;
    /// - the part shown when the host opened, or shown later on a Document after OpenEdit
    ///   (NST_ExtDoc_AGCR_UpdFalse_GoTo_PartFollowsRow) or with row triggers as below (the Sib_* cells add the part with
    ///   `Visible` bound to an extension global);
    /// - a host page type, source and route of `routes`;
    /// - a host with no OnFindRecord or OnNextRecord (BC reruns them after the action) and no event subscriber, no
    ///   OnAfterGetCurrRecord from a page extension but on a Document or a Card (this runner reruns a List host's on
    ///   First(), ExtAGCRListHost_ActionPartUpdateFalse_ExtAGCROnceAfterAction), and no OnAfterGetRecord from a page
    ///   extension;
    /// - an ask that does not come from within the host's own OnAfterGetRecord (BC shows a part that trigger updates
    ///   later than this runner does, NST_Doc_AGR_UpdFalse_GoTo_PartLagsRow);
    /// - a host with an OnAfterGetRecord, an extension's OnAfterGetCurrRecord on a Card, or another part with a row
    ///   trigger: a route of `triggered_routes` (the Sib_* cells: the part's Update adds nothing to any trigger's log).
    fn measured_shape(&mut self, part: &St, host: &St, route: Route) -> bool {
        let (shown, hidden) = {
            let h = host.borrow();
            let is_part = |(_, c): &(usize, St)| Rc::ptr_eq(c, part);
            (h.parts.iter().any(is_part), h.hidden_parts.iter().any(is_part))
        };
        if !shown && !hidden {
            return false;
        }
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let host_type = engine.object_facts[host_object].page_type_lower();
        let part_type = engine.object_facts[part.borrow().object as usize].page_type_lower();
        if part_type != "cardpart" || page_of(&engine, part).controls.iter().any(|c| c.part_page.is_some()) {
            return false;
        }
        if !routes(host_type, self.has_source(host)).contains(&route) {
            return false;
        }
        let host_page = page_of(&engine, host);
        let ext_declares = |name: &str| host_page.ext_triggers.iter().any(|(n, _, _)| n == name);
        let ext_curr_recs = host_page
            .ext_triggers
            .iter()
            .filter(|(n, _, _)| n == "onaftergetcurrrecord")
            .count();
        let ext_curr_rec = ext_curr_recs > 0;
        let asked_in_host_agr = self
            .pages
            .trigger_kinds
            .iter()
            .any(|t| t.kind == TriggerKind::AfterGetRecord && std::ptr::eq(t.page, Rc::as_ptr(host)));
        if (ext_curr_rec && !matches!(host_type, "document" | "card"))
            || ext_declares("onaftergetrecord")
            || asked_in_host_agr
            || engine.events.any_subscriber_of(host_object)
            || ["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(host, t))
        {
            return false;
        }
        let Some(others) = self.other_parts(part, host) else {
            return false;
        };
        let host_agr = self.declares_or_ext_declares(host, "onaftergetrecord");
        let triggered = host_agr || others.after_get_record || others.after_get_curr_record;
        // A Card's extension OnAfterGetCurrRecord is measured beside row triggers only (Sib_Card_AGCR_UpdFalse_GoTo).
        if ext_curr_rec && host_type == "card" && !triggered {
            return false;
        }
        if triggered && (!triggered_routes(host_type).contains(&route) || self.declares(host, "onaftergetcurrrecord")) {
            return false;
        }
        // Measured beside an extension's OnAfterGetCurrRecord: all three triggers together, or on a Document after OpenEdit
        // one of them alone.
        let sets = [host_agr, others.after_get_record, others.after_get_curr_record];
        let count = sets.iter().filter(|&&t| t).count();
        let measured_set = count == 3 || (count == 1 && (host_type, route) == ("document", Route::Edit));
        if triggered && !(ext_curr_recs == 1 && measured_set) {
            return false;
        }
        if hidden && !triggered && (host_type, route) != ("document", Route::Edit) {
            return false;
        }
        !ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(part, t))
            && !engine.events.any_subscriber_of(part.borrow().object as usize)
    }

    /// The row triggers of the parts below `host` other than `part`: `None` when one is not in a measured shape.
    /// Measured: a shown ListPart of the host, linked by a SubPageLink of `field()` and `const()` entries without
    /// SubPageView or Provider: at most one outside the FactBoxes whose own page declares OnAfterGetRecord, and at most one
    /// in the FactBoxes whose own page declares OnAfterGetCurrRecord (Sib_Sub_AGCR_UpdFalse_GoTo, Sib_Box_AGCR_UpdFalse_GoTo). No find trigger,
    /// subscriber or triggered part further down is.
    fn other_parts(&mut self, part: &St, host: &St) -> Option<OtherTriggers> {
        let engine = self.engine();
        let (shown, hidden) = {
            let h = host.borrow();
            (h.parts.clone(), h.hidden_parts.clone())
        };
        let mut triggered = OtherTriggers::default();
        let mut below = Vec::new();
        for (at, (idx, p)) in shown.iter().chain(&hidden).enumerate() {
            if Rc::ptr_eq(p, part) {
                continue;
            }
            below.extend(parts_of(p));
            if engine.events.any_subscriber_of(p.borrow().object as usize) {
                return None;
            }
            let declared: Vec<&str> = ROW_TRIGGERS
                .into_iter()
                .filter(|t| self.declares_or_ext_declares(p, t))
                .collect();
            let measured = match declared[..] {
                [] => continue,
                [t @ ("onaftergetrecord" | "onaftergetcurrrecord")] => {
                    let box_trigger = t == "onaftergetcurrrecord";
                    let seen = if box_trigger {
                        triggered.after_get_curr_record
                    } else {
                        triggered.after_get_record
                    };
                    !seen
                        && page_of(&engine, host).controls[*idx].factbox == box_trigger
                        && at < shown.len()
                        && engine.object_facts[p.borrow().object as usize].page_type_lower() == "listpart"
                        && page_of(&engine, host).controls[*idx]
                            .part_link
                            .as_ref()
                            .is_some_and(|link| measured_link(link, box_trigger))
                        && !page_of(&engine, p).ext_triggers.iter().any(|(n, _, _)| n == t)
                }
                _ => false,
            };
            if !measured {
                return None;
            }
            triggered.after_get_record |= declared[0] == "onaftergetrecord";
            triggered.after_get_curr_record |= declared[0] == "onaftergetcurrrecord";
        }
        while let Some(p) = below.pop() {
            if engine.events.any_subscriber_of(p.borrow().object as usize)
                || ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(&p, t))
            {
                return None;
            }
            below.extend(parts_of(&p));
        }
        Some(triggered)
    }

    /// The routes and asks of the cell whose pages `host` and its parts are, `part` one of its direct parts; `None` when they
    /// are no cell's.
    fn no_source_part_cell(&mut self, part: &St, host: &St) -> Option<&'static [(Route, Ask)]> {
        if !host.borrow().parts.iter().any(|(_, c)| Rc::ptr_eq(c, part)) {
            return None;
        }
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_objects: Vec<usize> = page_of(&engine, host)
            .controls
            .iter()
            .filter_map(|c| c.part_page)
            .collect();
        let table = self
            .has_source(host)
            .then(|| self.page_rec(host).borrow().table as usize);
        let cell = cells()
            .into_iter()
            .find(|cell| cell_reads_as(&engine, cell, host_object, &part_objects, table))?;
        drop(engine);
        let table_ok = match (cell.table, table) {
            (Table::Universal, Some(t)) => self.universal_fixture_code(t),
            (Table::Reporter, Some(_)) | (Table::None, None) => true,
            _ => false,
        };
        table_ok.then_some(cell.runs)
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

    /// What asks for the Update now on `host`: the action that runs (by its control's name), or a control's OnValidate.
    fn no_source_part_asked(&self, host: &St) -> Option<Asked> {
        let h = host.borrow();
        match (h.running_action, h.control_onvalidate.is_some()) {
            (Some(idx), false) => Some(Asked::Action(page_of(&self.engine(), host).controls[idx].name.clone())),
            (None, true) => Some(Asked::Validate),
            _ => None,
        }
    }
}

/// The pages `page` shows or hides as parts.
fn parts_of(page: &St) -> Vec<St> {
    let page = page.borrow();
    page.parts
        .iter()
        .chain(&page.hidden_parts)
        .map(|(_, c)| c.clone())
        .collect()
}

/// Whether page `host_object` with part pages `part_objects` (in control order) over `table` read as `cell`: each page and
/// its code line for line, the host's table when the cell names one, the subscribers, and the procedures the pages call
/// outside the cell (only `LOG_ADD`).
fn cell_reads_as(
    engine: &crate::Engine,
    cell: &Cell,
    host_object: usize,
    part_objects: &[usize],
    table: Option<usize>,
) -> bool {
    if part_objects.len() != cell.parts.len() {
        return false;
    }
    let program = &engine.program;
    let mut names = Names::default();
    let mut callees = Callees::new();
    let pages_ok = page_reads_as(program, host_object, &cell.host, &mut callees, &mut names)
        && object_code_reads_as(program, host_object, cell.host_code, &mut callees, &mut names)
        && part_objects.iter().zip(&cell.parts).all(|(&o, (lines, code))| {
            page_reads_as(program, o, lines, &mut callees, &mut names)
                && object_code_reads_as(program, o, code, &mut callees, &mut names)
        });
    if !pages_ok {
        return false;
    }
    let table_ok = match (cell.table, table) {
        (Table::Reporter, Some(t)) => table_is(engine, t, &REPORTER_TABLE, &mut callees, &mut names),
        (Table::Universal, Some(_)) | (Table::None, None) => true,
        _ => false,
    };
    let pages: Vec<usize> = std::iter::once(host_object)
        .chain(part_objects.iter().copied())
        .collect();
    let subscribers_ok = pages.iter().enumerate().all(|(at, &o)| {
        let want = cell.subscriber.filter(|&(of, _)| of == at).map(|(_, body)| body);
        subscribers_are(engine, o, want, &mut callees, &mut names)
    });
    // The pages' own procedures were compared with their code lines.
    callees.retain(|(o, _)| !pages.contains(o));
    table_ok && subscribers_ok && callees_with_calls_are(engine, &callees, &[LOG_ADD], &mut names)
}
