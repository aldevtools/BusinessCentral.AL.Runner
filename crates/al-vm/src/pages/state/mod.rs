//! The test client's state for one page, what a `TestControl` stands for (ADR-012), and the handles `Value::TestPage`
//! and `Value::TestControl` hold on them (ADR-072 decision 3). The state lives here, in the crate that reads and writes
//! it; `al-builtins` only stores, clones, drops and prints the handle (`al_builtins::page_handle`).
//!
//! A handle owns the same `Rc` the value held before the state moved here, so the count of references to a page does not
//! change: `page_held_bindings.rs` and `rows.rs` count them. Borrow the page with `st_of` (no new reference), take it
//! out of a value this code owns with `into_st`, and build a value with `page_value` (one new reference, as
//! `Value::TestPage(st.clone())` was).
//!
//! The test client's state of one page (`PageState`, 333 fields, `Default`; `PageState::closed` names
//! only the starting values that are not the default), its helper types (`PageMode`, `LookupKind`
//! (what put the page into lookup mode), `WindowRow`, `Cursor`, `ReadBackwards`, `ControlRef`,
//! `ControlTarget`) and the bridge to the handles in a `Value` (ADR-072 decision 3; moved here from
//! `al-builtins/src/value.rs`). Entry points: `st_of` (borrow the page of a `Value::TestPage`, no new
//! reference), `into_st`, `page_value`, `control_of`, `test_control`, `closed_page`,
//! `register_closed_page` (called by `Engine::with_config`).

mod after_go_to_key;
mod calls_after_open;
mod caption_set;
pub mod client_arrival;
mod close;
mod closed;
mod control_onvalidate;
mod editable_left;
mod list_view;
mod lookup_left;
mod marked_action;
mod mode_actions;
mod open_read_asks;
mod part_kept_view;
mod part_pass;
mod refresh;
pub mod row_block;
mod row_keyed;
mod stages;
mod tree_call_set;
mod window;
pub use after_go_to_key::AfterGoToKey;
pub use calls_after_open::{AfterOpenCall, CallsAfterOpen, Moves};
pub use caption_set::CaptionSet;
pub use close::{CloseOutcome, EarlierRecord, OwnSetRecord, RowGoneBy, ShownRow, veto_error};
pub use control_onvalidate::{ControlOnValidate, CurrPageSave, RecCall};
pub use editable_left::{EditableLeft, LeftValue};
pub use list_view::ListViewSwitch;
pub use lookup_left::LookupLeft;
pub use marked_action::{LastSave, MarkedAction};
pub use mode_actions::{EarlierOpen, ModeActions};
pub use open_read_asks::OpenReadAsks;
pub use part_kept_view::{KeptPartView, PartKeptView};
pub use part_pass::PartPass;
pub use refresh::{RefreshRequest, TakenRefresh};
pub use row_block::RowBlock;
pub use row_keyed::{RowKeyed, same_key};
pub use stages::{ActionSaveCaptions, ChainRefill, HeldAbove, ModalRun, PreviousOnTopRow, ReadUpFromLast, UnreadEdges};
pub use tree_call_set::TreeCallSet;
use window::Window;

use crate::pages::blank_record::NoRow;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_handle::{ControlHandle, PageHandle};
use al_builtins::value::{Instance, RecordState, RunPageLinkFill, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The page a `Value::TestPage` holds. Every handle in a run is built here (`page_value`, `closed_page`); one that
/// holds anything else is a bug (ADR-072 decision 3).
pub(crate) fn st_of(handle: &PageHandle) -> &Rc<RefCell<PageState>> {
    handle
        .get()
        .expect("a TestPage value whose handle holds no PageState (ADR-072 decision 3)")
}

/// The page of a `Value::TestPage` this code owns: the value's reference moves, no new one is made.
pub(crate) fn into_st(handle: PageHandle) -> Rc<RefCell<PageState>> {
    match handle.into_inner() {
        Ok(st) => st,
        Err(_) => panic!("a TestPage value whose handle holds no PageState (ADR-072 decision 3)"),
    }
}

/// A `Value::TestPage` on `st`: one more reference to the page.
pub(crate) fn page_value(st: &Rc<RefCell<PageState>>) -> Value {
    Value::TestPage(PageHandle::new(st.clone()))
}

/// What a `Value::TestControl` holds.
pub(crate) fn control_of(handle: &ControlHandle) -> &Rc<ControlRef> {
    handle
        .get()
        .expect("a TestControl value whose handle holds no ControlRef (ADR-072 decision 3)")
}

/// A `Value::TestControl` for `target` on `page`.
pub(crate) fn test_control(page: Rc<RefCell<PageState>>, target: ControlTarget) -> Value {
    Value::TestControl(ControlHandle::new(Rc::new(ControlRef {
        page,
        target,
        by_id: None,
    })))
}

/// The `Value::TestControl` `TestPage.GetField` gives for control `idx` of `page` (`get_field.rs`).
pub(crate) fn test_control_by_id(page: Rc<RefCell<PageState>>, idx: usize, by_id: ById) -> Value {
    Value::TestControl(ControlHandle::new(Rc::new(ControlRef {
        page,
        target: ControlTarget::Control(idx),
        by_id: Some(by_id),
    })))
}

/// A page of `object` that was never opened: what a declared `TestPage` or `Page` variable holds, and what `Clear`
/// leaves in one.
pub(crate) fn closed_page(object: u32) -> PageHandle {
    PageHandle::new(Rc::new(RefCell::new(PageState::closed(object))))
}

/// The page object of a `Value::TestPage` that is exactly what `closed_page` builds and that nothing else holds: the state
/// equals `PageState::closed` field by field (`PageState::is_closed`), and no other value, trap or part holds the handle. What
/// a declared variable holds, which a new session's variable holds too. `None`: a call opened it, trapped it or changed it in
/// any other way, or another holder shares it.
pub(crate) fn never_opened(handle: &PageHandle) -> Option<u32> {
    never_opened_with(handle, 1, 0)
}

/// [`never_opened`], for a caller that holds `holders` handles of the state itself (`state_stamp.rs` reads a clone of a
/// global) and knows of `notes` weak ones (`Session::start_notes`); any other weak handle refuses.
pub(crate) fn never_opened_with(handle: &PageHandle, holders: usize, notes: usize) -> Option<u32> {
    let st = handle
        .get::<Rc<RefCell<PageState>>>()
        .filter(|st| Rc::strong_count(st) == holders && Rc::weak_count(st) == notes)?;
    let st = st.try_borrow().ok()?;
    st.is_closed().then_some(st.object)
}

/// Tells `Value::default_for` how a closed page is built (it has no `Ctx` to ask). Every engine does this before it
/// makes a value, so no handle of a run holds anything but a `PageState`.
pub(crate) fn register_closed_page() {
    al_builtins::page_handle::set_closed_page(closed_page);
    al_builtins::instance_cycles::set_page_instances(page_instance);
}

/// The instance of a page value that no other value shares (`al_builtins::instance_cycles`).
fn page_instance(handle: &PageHandle, f: &mut dyn FnMut(&Rc<RefCell<Instance>>)) {
    let Some(st) = handle
        .get::<Rc<RefCell<PageState>>>()
        .filter(|st| Rc::strong_count(st) == 1)
    else {
        return;
    };
    if let Some(i) = st.try_borrow().ok().as_ref().and_then(|s| s.instance.as_ref()) {
        f(i);
    }
}

/// How a page was opened by the test client.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum PageMode {
    #[default]
    View,
    Edit,
    New,
}

/// What put a page into lookup mode. `PageState::lookup` says whether the mode is on (a page's code can switch it with
/// `LookupMode`); this says who asked for it first. The pins differ by kind, so a reader names the kinds it is pinned for.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum LookupKind {
    /// Nothing did: the page is not a lookup.
    #[default]
    None,
    /// `LookupMode(..)` was called on the page variable or on `CurrPage` (the mode it set is `PageState::lookup`).
    Variable,
    /// The static `Page.RunModal(Id, Rec)` or `Page.RunModal(0, Rec)` with its return value used: the call sets the mode, not
    /// `LookupMode(true)` on a page variable. Called as a statement the page is not a lookup
    /// (corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnNotUsed_WalkOnly).
    StaticRunModal,
    /// `TestField.Lookup()` opened the page over a TableRelation.
    Relation,
}

/// The route a cell has that opened a page and left it as it opened (`PageState::cell_route`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CellRoute {
    /// The test's own OpenView or OpenEdit.
    TestOpen,
    /// The static `Page.Run(Id, Rec)` caught by `TestPage.Trap`.
    TrappedStaticRun,
    /// The static `Page.Run(Id, Rec)` answered by a PageHandler.
    PageHandlerStaticRun,
    /// The static `Page.RunModal(Id, Rec)`, called as a statement, answered by a ModalPageHandler.
    StaticRunModal,
}

/// A row a repeater has populated: its primary key, the fields as stored when it was read and as
/// the page showed them after OnAfterGetRecord (the page keeps that buffer for the row while it
/// stays in the window, corpus:"TPARPS Tests":
/// OpenHostOnB reads `CALC`, which only the host's OnAfterGetRecord puts into Rec.Grp).
#[derive(Debug, Clone)]
pub struct WindowRow {
    pub key: Vec<Value>,
    pub stored: Vec<Value>,
    pub shown: Vec<Value>,
}

/// A part opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs` `open_part_on_moved_rec`), as it stood
/// then: its second read at the host's open needs the same row, the same view and a store no write changed since
/// (review of runner PR 10543, round 4, MED 1: read nothing to tell).
#[derive(Debug, Clone)]
pub struct MovedRecOpen {
    /// The primary key of the row.
    pub key: Vec<Value>,
    /// The change counter of the part's store then: the part's table has changed since when `tables_changed_since`
    /// names it.
    pub changes: u64,
    /// Rec's view: filters, key, order and MarkedOnly.
    pub view: std::rc::Rc<RecordState>,
    /// The row is the first of the view: the mark lasts through the calls the cells made on row 1 alone
    /// (`moved_rec_actions.rs` `moved_rec_unmark_row_one`).
    pub row_one: bool,
}

/// The row a List page left its new line for after the table field's OnValidate inserted it (`code_inserted_new_line.rs`).
#[derive(Debug, Clone)]
pub struct CodeInsertedRow {
    /// Its primary key.
    pub key: Vec<Value>,
    /// The number of test calls when the page landed on it.
    pub calls: usize,
    /// The refresh read another row after it, so the page reads it again before it leaves it (the FactBox host).
    pub read_before_leave: bool,
    /// Where the test stands in the calls measured on the FactBox host after the landing (`refuse_off_factbox_row`).
    pub factbox: FactboxStep,
}

/// The calls of the validation that left a new line for its row by `CurrPage.SaveRecord` or `CurrPage.Update(true)`
/// (`code_inserted_new_line.rs`): what may follow, and the page's record and the store as the save left them, which must stay so.
#[derive(Debug, Clone, Default)]
pub enum CodeInsertedSave {
    #[default]
    Off,
    /// The page left the line; its save runs now. `asked`: the call was `Update(true)`, which asks the refresh itself.
    Pending { asked: bool },
    /// `SaveRecord` saved: the `CurrPage.Update(false)` after it asks the refresh.
    Saved(Box<SavedView>),
    /// The refresh is asked: no further `CurrPage.Update` or `SaveRecord` in the validation.
    Asked(Box<SavedView>),
}

/// The page's record and the store's write mark right after the save of `CodeInsertedSave`. On the page with code
/// (`code_inserted_coded.rs`) the code may write other tables, so `rows` holds every stored row of the page's table instead.
#[derive(Debug, Clone)]
pub struct SavedView {
    pub rec: std::rc::Rc<RecordState>,
    pub writes: (i64, u64),
    pub rows: Option<Vec<Vec<Value>>>,
    /// The save ran code that is not a pinned page's under the effect gate of `code_inserted_extra.rs`: between the save and
    /// `CurrPage.Update(false)` the row may change through another record, or Rec's fields, but not both (`extra_code_kept`).
    pub extra: bool,
    /// On the later SetValue of a page of the page-with-code shape with other code, at its `CurrPage.Update(false)`: the row and
    /// Rec may both have changed since the save, the Update reads the row as stored
    /// (ListNewLineExtraCodeCodedRecModify.al, `update_after_code_inserted_save`).
    pub rec_free: bool,
    /// The end of the transaction's write log when the view was noted: what the code wrote after it
    /// (`extra_coded_other_row_modified`).
    pub noted_log: crate::state::WriteLogMark,
}

/// The calls measured on the FactBox host after the page left its new line for the row (`code_inserted_new_line.rs`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum FactboxStep {
    /// Not the FactBox host: the gate lets every call through.
    #[default]
    Off,
    /// The landing: reads, and one SetValue of a control without code.
    Landed,
    /// After that SetValue: reads, then `Previous()`, `Close()` or `OK()`.
    Typed,
    /// After `OK()`: its `Invoke`.
    OkAsked,
    /// `Previous()` on the empty view's only row answered false: reads, then `Next()`.
    PreviousNo,
    /// The page with triggers and a FactBox (`Triggers::FactboxExtra`) landed on the row: reads, and one SetValue of a control
    /// without code.
    ExtraLanded,
    /// After that SetValue: reads, then `OK()` (ListNewLineExtraCodeFactbox.al:319-434, :664-837).
    ExtraTyped,
    /// A page of the shape of the page with code (`CodedObjects::Extra`) after its one SetValue of a control without code:
    /// reads, then `OK()` (ListNewLineExtraCodeCodedPage.al:762-809).
    CodedExtraTyped,
    /// The page with code (`code_inserted_coded.rs`) after the landing and `steps` measured SetValues since: reads, a SetValue
    /// whose validation saves and refreshes the row again, or `OK()`.
    Coded { steps: u8 },
    /// Its SetValue runs: the validation must save the row, then `CurrPage.Update(false)`.
    CodedTyped { steps: u8 },
    /// After its `OK()`: the `Invoke`.
    CodedOk,
}

/// The page with code (`code_inserted_coded.rs`) before its new line lands on a row.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum CodedLine {
    #[default]
    Off,
    /// It opened on an empty view, its parts read the blank record.
    EmptyOpen,
    /// The first SetValue after `New()` runs, its parts read the new line before the validation: it must land.
    LineRead,
    /// It landed: `code_inserted_row` holds the steps after it, until the page closes.
    Landed,
    /// The first SetValue's validation raised an error before the landing (`CodedObjects::Extra`): the error reaches the test,
    /// and any later call on the page is refused.
    Failed,
}

/// Whose objects the page with code (`code_inserted_coded.rs`) is, line for line (`code_inserted_pinned.rs` `coded_code`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum CodedObjects {
    /// The probe's, ListNewLineFactboxesCode.al: assumption `list-new-line-coded-factboxes`.
    #[default]
    Probe,
    /// The reporter's repro of al-runner issue 8434, ListNewLineFactboxesRepro.al: assumption
    /// `list-new-line-coded-factboxes-repro`.
    Repro,
    /// Not either's code, a page of their shape (`code_inserted_coded.rs` `coded_extra_shape`) under the effect gate of
    /// `code_inserted_extra.rs`: assumption `list-new-line-extra-code-coded` (ListNewLineExtraCodeCodedPage.al).
    Extra,
}

impl CodedObjects {
    /// The assumption a step of the page with code runs under.
    pub fn assumption(self) -> al_builtins::assumptions::Assumption {
        match self {
            Self::Probe => al_builtins::assumptions::Assumption::ListNewLineCodedFactboxes,
            Self::Repro => al_builtins::assumptions::Assumption::ListNewLineCodedFactboxesRepro,
            Self::Extra => al_builtins::assumptions::Assumption::ListNewLineExtraCodeCoded,
        }
    }

    /// Whether a SetValue after the landing and `steps` earlier ones is measured: up to two on the probe's page
    /// (ListNewLineFactboxesCode.al:1407 `setvalue`, :1576 `setvalue2`), the one Value on the repro's
    /// (ListNewLineFactboxesRepro.al:639-647); on a page of their shape one SetValue of a control with code of its own
    /// (ListNewLineExtraCodeCodedSecondSetValue.al:746), or of a control without code (`refuse_off_factbox_row`).
    pub fn later_set_value(self, steps: u8) -> bool {
        match self {
            Self::Probe => steps < 2,
            Self::Repro | Self::Extra => steps == 0,
        }
    }

    /// Whether `OK()` after the landing and `steps` later SetValues is measured: after any of them on the probe's page (:1407
    /// `ok=`), after the one Value on the repro's (:646); on a page of their shape after the one SetValue of a control with
    /// code (ListNewLineExtraCodeCodedSecondSetValue.al:746), or of a control without code (`FactboxStep::CodedExtraTyped`).
    pub fn ok_after(self, steps: u8) -> bool {
        match self {
            Self::Probe => true,
            Self::Repro | Self::Extra => steps == 1,
        }
    }
}

/// Where the test client's cursor stands on a page (ADR-012).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Cursor {
    /// No row: an empty view.
    #[default]
    None,
    /// On a stored row (or, for a new record, the row being typed).
    Row,
    /// On the blank line an editable, insert-allowed repeater carries past its data
    /// (corpus:"Test Page New Row Line Tests").
    NewLine,
}

/// Why a part reads its rows last to first (see `PageState::read_backwards`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ReadBackwards {
    /// The host opens and the part's SubPageView names its linked field with `const`: 2 or 3 rows are pinned.
    AtOpen,
    /// The host moved back with Previous or First: 1, 2 and 3 rows are pinned.
    AfterMove,
}

/// What the repeater's page-variable controls show for a row: (control index, value) (`PageState::row_vars`).
pub type RowVars = Vec<(usize, Value)>;

/// What the repeater's expression controls showed when the list read a row: (control index, value; `None` when the expression
/// raised an error then) (`PageState::row_exprs`).
pub type RowExprs = Vec<(usize, Option<Value>)>;

/// The view of a page's record an action started from: filters, key, the fields of an ad-hoc key, Ascending
/// (`PageState::view_before_action`).
pub type ActionView = (Vec<al_builtins::filter::FieldFilter>, usize, Option<Vec<usize>>, bool);

/// What closed a page (`PageState::closed_by`), set where the close happens.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ClosedBy {
    /// `TestPage.Close()` ran to its end (no veto, no error) on a page the test opened with OpenEdit, OpenView or OpenNew.
    TestClose,
    /// `CurrPage.Close()`, or `Close()` of a Page variable.
    PageCode,
    /// An action that closes the page (OK, Cancel, LookupOK, ...), invoked by the test or a handler.
    Action,
    /// The platform, after a page handler returned and left the page open.
    Platform,
    /// Any other close: a refused or failed `TestPage.Close()`, the close at the end of the test, a modal page closed after
    /// its handler raised an error, an error while the page opened, a failed save.
    Other,
}

/// The start of a control's OnValidate, as the refresh it asks for reads it (`PageState::filters_before_validate`).
#[derive(Debug, Clone)]
pub struct ValidateStart {
    /// The filters of the page's record when the OnValidate began.
    pub filters: Vec<al_builtins::filter::FieldFilter>,
    /// The field values of the page's record when the OnValidate began (`refresh_new_line.rs` `get_record_free_cell`).
    pub fields: Vec<Value>,
    /// The page's `saves_asked` when the OnValidate began.
    pub saves_asked: u32,
    /// A save in the OnValidate moved a List from its new-row line onto the row page code found, in the cells of
    /// `refresh_new_line.rs` `found_row_cell`: the refresh reads the view as from that line (`validate_refresh_offers_line`).
    pub left_new_line: bool,
    /// The control's OnValidate as it returned without an error (`run_control_onvalidate`), for the refresh after it
    /// (`refresh_new_line.rs` `get_record_free_cell`); `None` while it runs and after an error.
    pub ran: Option<ControlOnValidate>,
}

impl ValidateStart {
    /// The start of an OnValidate on the page's record `rec`: its filters and field values.
    pub fn new(rec: &crate::records::Rec) -> Self {
        let r = rec.borrow();
        Self {
            filters: r.filters.to_vec(),
            fields: r.fields.to_vec(),
            saves_asked: 0,
            left_new_line: false,
            ran: None,
        }
    }
}

/// What the runner did at a `CurrPage.Close()` in an action before the restore was served.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum MainClose {
    /// Left Rec and read nothing more.
    #[default]
    Nothing,
    /// Read the shown row back, with one more read after the action.
    Read,
    /// Refused a moved Rec on a page without both row triggers.
    Refused,
}

/// How the action ran whose effects a page settles, for the close a deleted row forces (`pages/forced_close_events.rs`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum ActionRoute {
    /// No settling action, or one the close is not measured after.
    #[default]
    Other,
    /// The page's OnAction.
    OnAction,
    /// The OnAction of a page over the database that left another row in Rec than the page showed.
    OnActionOtherRow,
    /// A RunObject codeunit with TableNo, which got the page's record and left it on the same row.
    PassedRec,
}

/// The test client's state for one page (ADR-012). Fields grow with the
/// behaviours the corpus pins. A new field starts at its type's default (`PageState::closed`).
#[derive(Default)]
pub struct PageState {
    /// Object index of the page.
    pub object: u32,
    /// Open pages answer; closed ones, and ones torn down by an error in a row load,
    /// raise "The TestPage is not open." (corpus the file header of corpus:"TPT Teardown Tests").
    /// The page has been opened at least once (a Page variable that never ran has not).
    pub ran: bool,
    /// The id of the page's last open, from `PagesState::page_opens` (`consistent_marks/page_view.rs`).
    pub open_id: u64,
    pub open: bool,
    pub mode: PageMode,
    /// The running page: its globals hold `Rec`, `xRec` and `CurrPage`.
    pub instance: Option<Rc<RefCell<Instance>>>,
    pub cursor: Cursor,
    /// The page offers the trailing new-row line.
    pub new_line: bool,
    /// The cursor stands on a row that is not stored yet (OpenNew, New).
    pub draft: bool,
    /// Fields written by the client since the row was loaded.
    pub dirty: bool,
    /// The save of a changed row failed on a page whose ModifyAllowed is false (`SaveAbort`): the change stays shown, nothing is
    /// stored and a Next no longer moves (corpus:"LT Y80 Modify Denied Tests" Y80_MD_List_Set_Next_Next).
    pub save_aborted: bool,
    /// A TestField error or Error('') ended the save before an action on another page: the edit waits for the close
    /// (`read_page_again.rs` `save_beside_action`), until a SetValue.
    pub save_failed_beside_action: bool,
    /// A TestField error ended the save before an action of this page: its later actions do not run (`dirty_step.rs`
    /// `hold_save_error`), until a SetValue.
    pub test_field_holds_actions: bool,
    /// `Visible` of each control as it was when the page opened (the property is frozen then,
    /// corpus:"TPCL Tests"/AfterTheGlobalChanges_TheControlsOwnVisibleIsUnchanged).
    pub frozen_visible: Vec<bool>,
    /// A Card with a `Control::visible_row_field` control opened on a route no probe measured, on a major where such a
    /// control reads Yes (`freeze_visible`): the open runs, and a Visible read of such a control is refused.
    pub visible_route_unmeasured: bool,
    /// This open is one corpus pull request 1706 measured for its control expressions with a binary arithmetic operator
    /// (`client_arithmetic.rs`, set before OnInit of every open): their measured answers apply. Otherwise the page keeps
    /// main's way, the expressions run as AL code, and an error out of one is refused.
    pub client_arithmetic_measured: bool,
    /// On such a page, each Visible frozen at the open with its measured answer, with what main froze there: its value, or
    /// the refusal of an error out of it (`client_arithmetic_visible`). Empty when no answer was given.
    pub client_arithmetic_main_visible: Vec<(usize, Result<bool, al_builtins::native::Signal>)>,
    /// The session language when the page opened: OptionCaptionML shows the captions of that language, whatever
    /// `GlobalLanguage` says later (corpus:"LT AA Field Tests"/AA_OptionCaptionML_PageField, pages/extensions/
    /// ZModifyControls.al:322-360). `None` before the first open.
    pub open_language: Option<i32>,
    /// The caption each control's CaptionClass resolved to when the page filled: (control index, class text, caption).
    /// `Caption()` reads it without raising OnResolveCaptionClass again (corpus:"W2 Caption Tests"/ClaimedArea_CaptionReadTwice).
    pub control_captions: Vec<(usize, String, String)>,
    /// The context of each field caption `read_literal_field_caption` resolved or reused: (control index, the session's caption
    /// context revision, the bound subscriptions, the length of the page tree's call log at that read).
    pub literal_field_caption_contexts: Vec<(usize, u64, Vec<usize>, usize)>,
    /// Whether the open resolved the literal CaptionClass texts of the source table's fields (`own_area_caption.rs`):
    /// set by the first row fill since the open, cleared by the next open.
    pub literal_classes_at_open: LiteralClassesAtOpen,
    /// Why the caption in `control_captions` of a control is not known: (control index, refusal). `Caption()` refuses with it.
    /// Only read together with a `control_captions` entry of the same control, which an open clears.
    pub caption_refusals: Vec<(usize, String)>,
    /// The caption of each control over a table field whose CaptionClass is an expression, as the page filled it: (control
    /// index, caption, whether it is a subscriber's for an own area). `Caption()` reads it and runs nothing
    /// (corpus:"LT QD CaptionClass Areas"/Expression_PerRead_CallCount, corpus:"LT QD CaptionClass Areas"/Expression_ChangesRec, corpus:"LT QD CaptionClass Areas"/Expressions_FieldRefCaption); a subscriber's only while `own_area_control_caption_pinned` holds.
    pub field_captions: Vec<(usize, String, bool)>,
    /// What the AutoFormatExpression procedure of the table field under the page's format-procedure control gave at the last
    /// fetch that ran it: (control index, value); a read of the control takes it (`format_procedure.rs`).
    pub field_format_texts: Vec<(usize, Value)>,
    /// A TestPage GoToRecord is moving the page (`format_procedure.rs`).
    pub goto_record_moving: bool,
    /// Where a page whose open ran an AutoFormatExpression procedure stands in the probe's steps (`format_procedure.rs`).
    pub format_procedure_step: FormatProcedureStep,
    /// The open ran the CaptionClass expressions of the source table's fields with an empty record (`field_captions`).
    pub field_captions_opened: bool,
    /// The open ran the empty-record CaptionClass runs without a pinned number, or in a cell of `Session::caption_state_free_pin`:
    /// a dialog or an Error with a text raised by a later row run of the page refuses (`Session::fill_field_captions_with_row`).
    pub caption_dialogs_refused: bool,
    /// The open ran the empty-record CaptionClass runs without a pinned number (`Session::run_caption_empty_unpinned`): a Record
    /// write the walk of `effects.rs` let through refuses when a later row run's expression runs it
    /// (`Session::fill_field_captions_with_row`).
    pub caption_writes_checked: bool,
    /// The open has filled its first rows (`field_captions` no longer changes at the fills of the open itself).
    pub field_captions_settled: bool,
    /// The row (its field values) the CaptionClass expressions last ran with for the controls' captions.
    pub field_captions_row: Option<Vec<Value>>,
    /// A move whose row fills run no CaptionClass expression (GoToKey, GoToRecord and Previous on a Card or Document page).
    pub field_captions_quiet: bool,
    /// A move whose CaptionClass expression run with the new row is pinned (First and Last on a Card).
    pub field_captions_pinned_move: bool,
    /// A `Next()` of the page is filling its row.
    pub moving_next: bool,
    /// A fill after the open (a part refilled after its host moved) runs the CaptionClass expressions with its first row
    /// only, as the open does (record/captions/QdCaptionClassAreas.al:1022-1066 QO_Doc_OpenEdit_HostSteps).
    pub field_captions_fill_first: bool,
    /// The refill comes from a SetValue of the host's link field: when it finds no row it runs nothing
    /// (QdCaptionClassAreas.al:1068-1100 QO_Doc_OpenNew `no_setvalue`).
    pub field_captions_link_refill: bool,
    /// A FactBox part of a Provider chain at the refill after its host was inserted by the first call on a part (`stages.rs`).
    pub chain_refill: ChainRefill,
    /// The part does not read again when Close inserts its new host row (`draft.rs` `quiet_parts_at_new_host_close`).
    pub quiet_at_close: bool,
    /// The fields of the new row once it started (after the filters stamped it and OnNewRecord ran): what the test typed since
    /// is what differs from it (`dirty_step.rs` `refuse_action_on_new_host_with_parts`).
    pub draft_start: Option<Vec<Value>>,
    /// The new row is the one TestPage.OpenNew started (not a later New() or a filter's new row): its parts' blank reads are
    /// pinned (`card_part_new_host.rs`).
    pub draft_from_open: bool,
    /// A `RunPageMode = Create` action of a page that cannot insert shows a stored row (`open_mode`): the caption keeps
    /// `New - ` in front.
    pub create_shown_row: bool,
    /// The new row is the one TestPage.New() started (`new_record`): a part without a link inserts it at its first call as on
    /// OpenNew's row (`new_host_part_access.rs`).
    pub draft_from_new: bool,
    /// The test made a call on a new line that the caption cells of a standalone ListPart do not make there
    /// (`listpart_own_caption.rs` `note_new_line_call`); an open clears it.
    pub unmeasured_new_line_call: bool,
    /// The test moved on this page or called New() since it opened: a filter after that is unmeasured there
    /// (`listpart_own_caption.rs` `note_new_line_call`).
    pub moved_since_open: bool,
    /// How the client came to its row (`pages/client_row.rs`).
    pub client_arrival: client_arrival::ClientArrival,
    /// A part a Visible expression hid at open has been visible since, at one of the times the runner looks: the refill as
    /// the host opens, a later refill, before or after an action's body (`provider_hidden.rs`).
    pub seen_visible: bool,
    /// A part without a source table or record triggers has been visible at the open or at an action start
    /// (`provider_hidden.rs`), also when `seen_visible` was lowered since.
    pub shown_since_open: bool,
    /// This part read its rows at a host move that left its link as it was (`goto_record_same_link.rs`).
    pub read_at_unchanged_link: bool,
    /// The host's key when this part was last synced to its link.
    pub host_key_read: Option<Vec<Value>>,
    /// Such a part was visible at its host's last refill (`provider_hidden.rs`).
    pub visible_at_sync: bool,
    /// The body of the action running on the host turned this part of the journal shape visible: the database store's change
    /// counter after the part's first read, taken after the host's refresh that follows the action (`hidden_part_journal.rs`).
    pub journal_turned: Option<u64>,
    /// The test's last call on this host of the journal shape was the GoToRecord that stayed on its row and read nothing
    /// (`hidden_part_journal.rs` `journal_part_stays`); the test's next method of the page, the next action's body and an open
    /// clear it.
    pub journal_stayed: bool,
    /// Where an action of a Document page stands that saved a SetValue of the host before its trigger (`stages.rs`).
    pub field_captions_action_save: ActionSaveCaptions,
    /// The rows a repeater page has populated (its window), by primary key, and what their loads showed about the view.
    pub window: RowBlock,
    /// The page opened as a temporary Worksheet whose rows a procedure set before the open (`open_temp_ws_preloaded`).
    pub temp_ws_preloaded: bool,
    /// The control validation that runs is an edit of that page the corpus pins, noted with the number of moves and writes
    /// the test had made (`temp_ws_edit_begin`).
    pub temp_ws_edit: Option<(usize, crate::pages::open::TempWsEdit)>,
    /// The page runs from `CurrPage.Run()` in its own procedure (`run_page_var`), not from a Page variable's `Run()`.
    pub run_by_currpage: bool,
    /// The page dropped a key the test typed into a stored row (`typed_key_dropped_on_currpage_run`).
    pub typed_key_dropped: bool,
    /// The open read of a descending find list went up from the row it opened on, the last row of the view: the window holds
    /// the rows above it in client order and the cursor stands on its last row (see `read_rows_up_from_the_last`).
    pub window_read_up: bool,
    /// The open read of a descending find list without row triggers stopped a full window of rows above the row it opened on,
    /// the last row of the view, with rows above still unread: `First` reads them (see `first_above_the_find_list_window`).
    pub window_top_unread: bool,
    /// The open read of a plain list on the row its OnOpenPage left Rec on held more rows than a window (`stages.rs`).
    pub moved_rec_open_partial: Option<UnreadEdges>,
    /// A modal list in a key other than the primary key that opened on the last row of its descending view (`stages.rs`).
    pub read_up_from_last: ReadUpFromLast,
    /// The open read of a list with OnFindRecord and OnNextRecord stepped back from a full first window over the rows above it
    /// (al-runner issues 5887 and 9957; `stages.rs`): the moves on those rows are `Session::move_from_rows_held_above`.
    pub window_held_above: Option<HeldAbove>,
    /// The page is landing on its first row as it opens (the reads of a view that ends inside the window differ there).
    pub landing_first: bool,
    /// The client has read this page's rows since it opened (`populate_window_in_view`).
    pub window_was_read: bool,
    /// The open read served this part as filled before its first read (`part_filled_before_read.rs`).
    pub filled_part_read: bool,
    /// A part served as filled was read again: its close is not measured.
    pub filled_part_reread: bool,
    /// The client's cursor row of such a part: its key at the open read and after each test call on the part.
    pub filled_cursor_key: Vec<Value>,
    /// Rec stood on a row when this part's OnOpenPage ended (`part_filled_before_read.rs`).
    pub positioned_at_part_open: bool,
    /// Whether Rec stood on a row when this part's first OnFindRecord was asked (`part_filled_before_read.rs`).
    pub stood_before_first_find: Option<bool>,
    /// What the landing running now must know of the first-row `=>` answer it follows (`open/first_row_which.rs`).
    pub first_row_landing: crate::pages::open::FirstRowLanding,
    /// The landing read started with OnFindRecord(`-`) after a TestPart filter (`find_list_part`): the window starts
    /// at the first row of the view, so the open read's tail does not step back with OnNextRecord(-1).
    pub landed_from_view_start: bool,
    /// The window the page holds starts at the first row of the view: such a landing read, or the open read of the same part
    /// whose OnNextRecord(-1) answered 0 (`part_filter_find.rs`); cleared by the next window read.
    pub find_window_at_view_start: bool,
    /// The page opens on the row its OnOpenPage left Rec on, not the first of the view: a list's open read also reads the
    /// rows above it (see `read_rows_above_the_moved_rec`).
    pub open_reads_above: bool,
    /// The stored row an open left Rec on, on a page of `temp_list_opens_from_rec` (`note_temp_list_open`); taken by the
    /// open read.
    pub temp_list_open_row: Option<Vec<Value>>,
    /// The list opened on the row its OnOpenPage left Rec on (see `open_on_rec_moved_by_onopenpage`).
    pub opened_on_moved_rec: bool,
    /// The client read the rows around the cursor row again after a move onto a deleted row (`moved_onto_deleted`): Previous
    /// from the new-row line right after reads the last row as a move between rows does (Y80_Moved_All_FirstOntoDeleted
    /// `previous log`). Cleared by the next First, Last or Previous.
    pub refreshed_after_gone_move: bool,
    /// An action of the page ran since it opened: a row an action deleted is not the pinned `moved_onto_deleted` shape (that
    /// one is pinned for a row the test code deleted; corpus:"LT PnG Refresh" ListLosesOneOfTwoRowsWithoutUpdate pins another log).
    pub action_ran: bool,
    /// The page settled on the row after the one an action deleted (`arrive_after_gone_row`): the refresh that follows does not
    /// read that row first.
    pub gone_row_settled: bool,
    /// A list part opens on the row the host's code left its Rec on (`part_rec_row.rs`): its open read reads the rows above.
    pub part_on_host_row: bool,
    /// With `part_on_host_row`: the part opens on the row its OnOpenPage left Rec on (`open/part_rec_row.rs`
    /// `open_part_on_moved_rec`, `part_refill_at_open.rs` `reread_moved_rec_part`): after the rows above, the client
    /// does not read that row again; it reads it at the part's next read or its host's close.
    pub part_row_read_deferred: bool,
    /// The part's OnOpenPage moved Rec (`open/part_rec_row.rs` `note_part_rec_moved`); taken by its open read.
    pub part_rec_moved_by_onopenpage: bool,
    /// Before the part's open applied its SubPageView and SourceTableView, its Rec was in an order other than the
    /// primary key ascending: the host's code set it (`open/part_rec_row.rs` `note_part_order_before_view`, read by
    /// `own_order_before`).
    pub part_order_set_before_view: bool,
    /// The key and direction the host's code set on the part's Rec (and Rec's order counter at the reset), which the open reset (`open/part_rec_row.rs`
    /// `note_part_order_before_view`), until the open read gives it back or lets it go (`restore_part_order`).
    pub part_order_reset: Option<(usize, bool, u32)>,
    /// The host's read of the move running now asked this moved-Rec part's `Update`: it reads again once the move's
    /// reads of the host's linked parts ended (`part_refill_at_open.rs` `reread_moved_rec_parts_pending`).
    pub moved_reread_pending: bool,
    /// The row the client shows of a part whose Rec the host's OnValidate moved by code, until the test's next call
    /// that is no value read or Close: its value reads and the host's Close read it, not Rec (`moved_rec_actions.rs`
    /// `moved_rec_after_part_call`, `pinned_shape.rs` `note_tree_call`).
    pub client_row: Option<Vec<Value>>,
    /// The OnValidate the test's SetValue of a served moved-Rec part or host runs, while it runs
    /// (`moved_rec_actions.rs`).
    pub moved_rec_write: Option<super::part_refill_at_open::WriteCode>,
    /// With `part_rec_moved_by_onopenpage`: Rec as the part's OnOpenPage left it, when Rec was in the page's own order
    /// before it (`own_order_before`), so the key, order and marks Rec has are the ones the page or its OnOpenPage set
    /// (`note_part_rec_moved`); taken by its open read.
    pub part_view_set_by_onopenpage: Option<RecordState>,
    /// The part opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs` `open_part_on_moved_rec`): the
    /// state its second read at the host's open is measured from.
    pub part_opened_on_moved_rec: Option<MovedRecOpen>,
    /// The page's source is temporary and its OnOpenPage left Rec as it stood before (key, order, filters and row): the row
    /// was set before the open, for example by a procedure of the page variable (see `rec_moved_by_onopenpage`).
    pub onopenpage_kept_rec: bool,
    /// The page is a part over a temporary source with OnOpenPage and OnFindRecord whose Rec named a stored row when its
    /// OnOpenPage ended (`part_open_pins.rs` `open_cell_first_read_forward`).
    pub onopenpage_left_a_row: bool,
    /// Such a part whose OnOpenPage asked its own `CurrPage.Update(false)` once (`part_refill_at_open.rs`
    /// `refill_part_asked_at_open`).
    pub onopenpage_asked_one_update: bool,
    /// Until the page has its first row, a Card's Rec as it stood when OnOpenPage started; and whether OnOpenPage left Rec on
    /// another primary key (`handed_moved.rs`).
    pub rec_before_onopenpage: Option<Rc<RefCell<RecordState>>>,
    pub rec_moved_from_before_onopenpage: bool,
    /// The value the page's DataCaptionExpression returned at its last evaluation, which happens when a row arrives
    /// (`data_caption_run.rs`); a TestPage's Caption() shows it without evaluating the expression again.
    pub data_caption_value: Option<String>,
    /// The page globals the DataCaptionExpression assigned, by global index: the page's code and controls see them only from
    /// the next row that arrives (`data_caption_run.rs`).
    pub data_caption_pending: Vec<(usize, Value)>,
    /// A row trigger ran since the DataCaptionExpression last did: it runs before the next trigger other than OnAfterGetRecord
    /// and before the test code touches the page.
    pub data_caption_due: bool,
    /// The static `Page.Run(Id, Rec)` or `Page.RunModal(Id, Rec)` of AL code runs this page with a record and no field number
    /// (`PageState::static_run`).
    pub static_run_record_only: bool,
    /// AL code's static run named this page by number (`Page::X`), not by its qualified name.
    pub static_run_by_id: bool,
    /// What page code assigned to `CurrPage.Editable` while this page opened (`OpenEditable`). Set again at each open.
    pub open_editable: OpenEditable,
    /// What OnInit and the opens before this one left for the OK of a lookup run (`lookup_ok_assigned.rs`).
    pub editable_left: EditableLeft,
    /// Page code assigned `CurrPage.Editable` after the page opened (a row trigger, an action, a procedure another page
    /// called). Set again at each open.
    pub editable_set_after_open: bool,
    /// The filters the test's `TestFilter.SetFilter` put on fields of Rec, with the text it typed (`filter.rs`). Read through
    /// `PageState::test_typed_filter`, which checks that the filter is still on the field. Cleared at the open and the close.
    pub test_filters: Vec<TestTypedFilter>,
    /// The field the test's last `TestFilter.SetFilter` named, also when it took the filter off.
    pub test_filter_named: Option<usize>,
    /// How the TestPage reads the filters of Boolean, Option and Enum fields (`filter_reading.rs`). Reset at the open and
    /// the close.
    pub filter_reading: crate::pages::filter_reading::FilterReading,
    /// The DataCaptionExpression of this page ran at the open as `data_caption_open.rs` measured: a TestPage's Caption() shows
    /// what that run left (`data_caption_value`) and does not evaluate the expression again. Cleared at the next open.
    pub data_caption_at_open: bool,
    /// This Worksheet's DataCaptionExpression did not run at the open, where BC runs it, in this cell of
    /// `data_caption_kept_open.rs`: a TestPage's Caption() refuses, and CurrPage.Caption on an assumed cell. Cleared at the next open.
    pub data_caption_open_kept: Option<crate::pages::data_caption_kept_open::KeptOpen>,
    /// What this page variable's `SetTableView` and `RunModal` calls were, for the modal shape of `data_caption_kept_open.rs`.
    pub data_caption_kept_modal: crate::pages::data_caption_kept_open::KeptModalCalls,
    /// The measured cell of corpus:"TRG Tests" this page opened in (`ws_trigger_order.rs`). Cleared at the next open.
    pub ws_trigger_order: Option<crate::pages::ws_trigger_order::WsTriggerOrder>,
    /// A lookup page handed the related row a field holds opens on it as a list opens on a row its OnOpenPage left Rec on
    /// (`lookup_start.rs`).
    pub lookup_held_row: bool,
    /// The filters a variable control's lookup page has to hold after each of its triggers (`relation_lookup_variable.rs`).
    pub lookup_filters: Option<(String, Option<String>)>,
    /// Set by the opener for the page's next open: while OnOpenPage runs, Rec's buffer is not pinned and a use that reads it
    /// refuses with this reason (`RecordState::unpinned_buffer`; a page an action opens through `RunPageLink`).
    pub open_rec_unpinned: Option<&'static str>,
    /// The page was opened by an action through `RunPageLink` (set as it opens, from `open_rec_unpinned`).
    pub run_page_link_opened: bool,
    /// Its OnOpenPage moved Rec to a linked row with a FindFirst or FindLast that found one.
    pub run_page_link_open_moved: bool,
    /// The filters Rec had before OnOpenPage, when a measured action with `RunPageMode = Create` opened the page
    /// (`runobject/create_onto_view.rs` `measured`); every open clears it.
    pub create_action_filters: Option<Vec<al_builtins::filter::FieldFilter>>,
    /// Set by the opener for the page's next open: such an action.
    pub open_create_measured: bool,
    /// Set by the opener for the page's next open: an action whose OnOpenPage reads of Rec the corpus measured
    /// (`runobject/create_onto_view.rs` `open_reads_measured`).
    pub open_reads_measured: bool,
    /// Set by the opener for the page's next open: the values an action's `RunPageLink` fills into Rec before OnOpenPage
    /// (field position, value), with the link's filters (`RecordState::run_page_link`). `None`: the link fills nothing pinned.
    pub open_rec_fill: Option<RunPageLinkFill>,
    /// A temporary Worksheet opened on the row in a key other than the primary key that was set before the open: it reads each
    /// row once more, as a list over a database table in such a key does (see `reads_once_more_in_its_key`).
    pub temp_reads_once_more: bool,
    /// The list opened in a key other than the primary key (key index, ascending) and read its row once more for it; it reads
    /// each row once more at Next and Previous while Rec stays in that key and order (see `reads_once_more_in_its_key`).
    pub reads_once_more_in: Option<(usize, bool)>,
    /// The page is reading the rows it shows as it opens: from the open, or from a refresh that reads them again as the open
    /// does (`replay_open_reads`, `lookup_next_refresh`).
    pub open_read: bool,
    /// The page is in the read of the open itself (not a later read that replays it) and no OnAfterGetRecord of that read has
    /// ended yet: the moment the extension columns of `pages/ext_column_visible.rs` take their Visible after.
    pub before_first_open_row: bool,
    /// A part opened (its own OnOpenPage ran) and its host has neither synced nor closed it since (`open_parts`, `sync_part`,
    /// `mark_closed`): `sync_part` keeps it only for its own fill, the first fill of `first_row_which.rs`. It holds the
    /// number of database writes (`WriteCounts::all`) the part's own open made, so that fill can tell whether the part's
    /// own OnOpenPage wrote the database.
    pub part_first_fill: Option<u64>,
    /// `WriteCounts::all` as this page's last open began (`load_lines_which.rs`).
    pub writes_before_open: u64,
    /// The columns (control indices) that first OnAfterGetRecord turned from hidden to shown (`pages/ext_column_visible.rs`
    /// `ext_column_shown`); set anew by every open.
    pub ext_columns_shown: Vec<usize>,
    /// What the page shows when its view holds no row (`blank_record.rs`, the only writer of the landing states). Set anew by
    /// every open. Private: read it with `no_row()`, write it with `set_no_row` and `drop_held`.
    no_row: NoRow,
    /// The view held rows when the test's last field or action call on the page showing its blank record ended (`blank_record.rs`
    /// `page_code_ran`). Private: read it with `blank_view_filled()`; every `set_no_row` clears it.
    blank_view_filled: bool,
    /// The blank record came from a measured landing of a list-like page opened for edit, where GoToKey of the test answers No
    /// (`blank_record_filters.rs` `test_go_to_key`); false for a blank record of another origin (the row is gone). Private: read
    /// it with `blank_go_to_key_no()`; every `set_no_row` clears it.
    blank_go_to_key_no: bool,
    /// The values `land_filtered_record` gave a Rec that was blank before. `page_get_record` hands them back after the result
    /// OK and reads a Rec that still holds them as main read the blank one after another close.
    /// `set_no_row(Off)` clears it (every open, and a move to a row).
    pub(in crate::pages) blank_filled_rec: Option<super::blank_record_filters::LandedValues>,
    /// The Rec values a measured open over an empty view left on a page that shows no row (`empty_view_open.rs`); set anew by
    /// every open. `cancelled_lookup_key_fields` reads a Rec that still holds them as main read the blank Rec.
    pub empty_open_fields: Option<Vec<Value>>,
    /// The measured open over an empty view that left `empty_open_fields` ran no AL code and did not mark its assumption
    /// (`empty_view_open.rs`, `silent_lookup_open`): a reader of those values marks it, unless a pin answers that read.
    pub empty_open_silent: bool,
    /// A measured lookup open over an empty view left a Worksheet on its new line (`EmptyOpen::LookupWorksheet`): its OK is
    /// found (`lookup_ok_pinned`); set anew by every open.
    pub empty_open_line_lookup: bool,
    /// The part reads its rows last to first, once each, at its next fill: as it opens with its host (see
    /// `view_names_link_field`), or after its host moved back (see `sync_parts_after_move`).
    pub read_backwards: Option<ReadBackwards>,
    /// `CurrPage.SetSelectionFilter(Rec)` ran on this page while it stood on no row: the part's next refresh with its host
    /// drops the filter (corpus:"LT HPSF Tests").
    pub selection_on_rec: bool,
    /// The control that has the client's focus, and whether it is on the current row. Moving
    /// focus to a non-key control of a new row is what inserts it (corpus
    /// the file header of corpus:"TPBK Tests").
    pub focus: Option<usize>,
    pub focus_in_row: bool,
    /// Validation errors the client holds: (control index, stored text).
    pub errors: Vec<(usize, String)>,
    /// A SetValue of a value that is not a Text, whose text is longer than the control's field: (control index, the text, the error
    /// the save raises). The control shows the text; the next SetValue of the control drops it; the Close raises the error
    /// (corpus:"LT Y80 ST Tests" Y80_ST_Card_ShortCtl_*).
    pub deferred_overlong: Option<(usize, String, String)>,
    /// A dialog holds the error of its landing and shows blank controls (`dialog_open.rs`, `held_dialog_control`).
    pub held_dialog: bool,
    /// An action's dialog failed at its open and the Invoke goes on (`dialog_open.rs`, `Fate::Dropped`). The target of a modal
    /// action has a new state per Invoke, so nothing clears it.
    pub dropped_at_open: bool,
    /// The control and the list row (its key) where a control's ValuesAllowed refused an entry: a Value read of that control on
    /// another row is not pinned (corpus:"LT Y37 VA Tests"/LT_C315_List_RepeaterRecField).
    pub values_allowed_refused_row: Option<(usize, Vec<Value>)>,
    /// The controls among `errors` whose refusal was an error of an AL trigger (the table's or the control's OnValidate),
    /// not one of the client's own checks, with the trigger's message: Close validates those again
    /// (corpus:"LT AH Card Tests"/Close_AfterRefusedOnValidate).
    pub trigger_errors: Vec<(usize, String)>,
    /// A RunObject action saved the row's edit before its target ran (pages/actions/
    /// Y45SaveBeforeAction.al:431 List_SetName_RunObjectCodeunit): a list reads its rows again after the codeunit.
    pub saved_before_run_object: bool,
    /// A SetValue left the row dirty since the last save: an action's save runs the modify chain even when the value is the one
    /// stored (pages/actions/Y45SaveBeforeAction.al:371 Card_SetSameName_Action).
    pub set_value_held: bool,
    /// With `set_value_held`: one of those SetValue changed the row, also when a later one set it back
    /// (`part_call_stores_pending.rs` `holds_stored_values`).
    pub set_value_changed: bool,
    /// While the row is dirty: a SetValue changed a value of Rec since the row was read (`Session::note_set_value`).
    pub set_value_changed_rec: bool,
    /// While the row is dirty: an expression control's SetValue inserted it, so the next save modifies it (`expr_set_value.rs`).
    pub(crate) inserted_row_unsaved: bool,
    /// The row an OnModifyRecordEvent subscriber refused to save (AllowModify false): the page does not save it again; another
    /// edit saved after it is not pinned (al-vm pages/draft.rs `save_row`).
    pub modify_vetoed: Option<Vec<Value>>,
    /// The key of a row that the validation wrote before its `Error('')` ended a `SetValue` quietly: the page still holds
    /// the row as before, so its next save of that row is refused (`empty_table_error.rs` `note_row_written_under_page`)
    /// until the page reads a row again (`empty_table_error.rs` `drop_row_written_under_page`).
    pub row_written_under_page: Option<Vec<Value>>,
    /// A new line of this part was inserted before a host action: the part's refresh after the action stays on it
    /// (pages/actions/Y45SaveBeforeAction.al:1748 Doc_Existing_NewLine_Action `...;C H1;lC 30000`).
    pub inserted_before_host_action: bool,
    /// The call depth (`Session::frames`) at which the client's save of this page's row last failed, cleared before each step
    /// the client saves for: tells the save before a step from a save the step's own code made.
    pub save_failure_depth: Option<usize>,
    /// The call depth of the client's save before an action whose every error is held (`dirty_step.rs` `saves_before_action`);
    /// set only while that save can run.
    pub save_before_action_depth: Option<usize>,
    /// The client's save of this page's row before a step failed (pages/actions/Y45SaveBeforeAction.al:1808
    /// Card_ModifyError_Action_PageState): the page keeps the edit and one validation error; see `pages/dirty_step.rs`.
    pub save_failed: bool,
    /// The started line's insert was refused and the client moved on without raising
    /// (corpus:"IPF Tests"): `refused` keeps the line, `pending`
    /// is the line left behind by Previous()/First(), whose insert fails again at Close().
    pub refused: bool,
    /// How the last close ended (`close.rs`).
    pub close: CloseOutcome,
    /// How the current modal run started (`stages.rs`).
    pub modal_run: ModalRun,
    /// The RunPageMode of the action whose RunObject opened the page; `None`: AL code or the test opened it.
    pub action_run: Option<al_ir::RunMode>,
    /// The current run is a `RunModal` compiled in the method body of the innermost running `asserterror`
    /// (`Session::run_modal_asserted`, set by `page_var_run_modal` and by the static `Page.RunModal` at each run).
    pub run_asserted: bool,
    /// The record the closed page hands back (`modal_answer.rs` `note_left_record`): to the `Rec` of `Page.RunModal(Id, Rec)`, and
    /// with `selection_assumed` to `GetRecord` of a Page variable too.
    pub selection: Option<Vec<Value>>,
    /// `selection` rests on assumption `modal-builtin-ok-cancel-shapes`, and this is the earlier rule's record: the record
    /// `selection` is written into carries the mark of `records/handed_back.rs` for the fields that differ.
    pub selection_assumed: Option<EarlierRecord>,
    /// The current `RunModal` of a Page variable began with the row its earlier run closed on in `Rec` (`page_var_run_modal`).
    pub run_on_held_row: bool,
    /// What the page's own code did with `CurrPage.SetRecord` in this run (`close.rs`).
    pub own_set_record: OwnSetRecord,
    pub pending: Option<Vec<Value>>,
    /// Opened by AL code (`Page.RunModal`, `Page.Run`) and answered by a handler, not by the test.
    pub modal: bool,
    /// The current run is AL code's non-modal `Page.Run` (`note_page_run`, `page_run_close.rs`); cleared when the page closes.
    pub page_run: Option<super::page_run_close::PageRun>,
    /// The first calls AL code made on this page through its Page variable or `CurrPage`, at most three
    /// (`note_page_code_call`, `page_run_close.rs`).
    pub code_calls: Vec<al_builtins::page_op::PageMethod>,
    /// AL code called `CurrPage.SetTableView` on this page since it opened (not capped like `code_calls`). The left-row cells
    /// (`validate_left_row.rs`) do not measure it: it replaces the view the filters built.
    pub set_table_view_called: bool,
    /// The filters OnOpenPage left on the page's record, when none stood before it (`None`: OnInit or a handed record set some, or
    /// the page has no source). Whether a filter that stands at an OnValidate came from OnOpenPage (`validate_left_row.rs`).
    pub open_page_filters: Option<Vec<al_builtins::filter::FieldFilter>>,
    /// AL code called a method but `Caption` on the page, for any number of calls (`code_calls` keeps only the first).
    pub code_called_but_caption: bool,
    /// Whether the last run of this variable was modal (`None` before the first run): a second non-modal Run runs OnInit again.
    pub last_run_modal: Option<bool>,
    /// The run's handler has the page, or the platform closes it: the run has not returned (`page_held_bindings.rs`).
    pub run_answering: bool,
    /// What the last run left of a Page variable's form (`platform_close.rs`).
    pub variable_form: crate::pages::platform_close::VariableForm,
    /// Rec stands on a row the variable's new form gave it, not on the one SetRecord gave the released form (`platform_close.rs`).
    pub row_assumed: bool,
    /// The runs of the variable so far (`platform_close.rs`).
    pub variable_runs: crate::pages::platform_close::VariableRuns,
    /// The rows of a tree (a repeater with ShowAsTree) expanded with `Expand(true)`, by primary key.
    pub expanded: Vec<Vec<Value>>,
    /// The rows a tree shows (its cut), by primary key, as last computed (`apply_tree_cut`).
    pub tree_shown: Vec<Vec<Value>>,
    /// The rows a tree with row triggers read when it opened but does not show (below a collapsed row), in the view's order:
    /// they are not in `window`, and an Expand moves them there without reading them again.
    pub tree_hidden: Vec<WindowRow>,
    /// The level of each row of a tree whose IndentationColumn is a page variable, by primary key: the variable's value after
    /// OnAfterGetRecord last ran for the row (`pages/open/tree_var.rs`).
    pub tree_levels: RowKeyed<i32>,
    /// The page is in lookup mode (what `LookupMode()` answers). What put it there is `lookup_kind`.
    pub lookup: bool,
    /// What put the page into lookup mode; it stays when the page's code switches the mode off with `LookupMode(false)`.
    pub lookup_kind: LookupKind,
    /// OnOpenPage switched `lookup`: the mode the page was opened in (`opened_as_lookup`).
    pub lookup_before_open_trigger: Option<bool>,
    /// For a relation's lookup page: the pinned place of the control that opened it, and what closed it
    /// (`pages/relation_lookup_close.rs`).
    pub relation_origin: Option<crate::pages::relation_lookup_close::RelationOrigin>,
    pub relation_close: Option<crate::pages::relation_lookup_close::RelationClose>,
    /// The `Action` the page closed with, once it has.
    pub result: Option<String>,
    /// `TestPage.Trap()` was called on this variable and no page has been caught yet.
    pub trapping: bool,
    /// The refresh the page waits for and what was noted for it (`refresh.rs`).
    pub refresh: RefreshRequest,
    /// The first scan on a saved OpenNew Document, independent of the bounded test-call log.
    pub saved_scan: Option<crate::pages::part_host_update::SavedScan>,
    /// The host row to reread before SetValue (OpenEdit) or the second scan (saved OpenNew).
    pub deferred_part_drilldown_refresh: Option<crate::pages::part_host_update::DeferredReread>,
    /// `CurrPage.SaveRecord` ran in the action being invoked.
    pub save_record_called: bool,
    /// A part's: the host value its one `field()` link entry was last built from (`goto_record_same_link.rs`).
    pub link_host_value: Option<Value>,
    /// A part's: its table's stamp and the rollbacks so far when its link last made it read (`goto_record_same_link.rs`).
    pub link_read_stamp: Option<(u64, u64)>,
    /// A SetValue on a control of this page is running its validation (CurrPage.SaveRecord inside it keeps xRec).
    pub validating_control: bool,
    /// Rec before the control was typed whose validation runs now (`pages/part_insert_xrec.rs`).
    pub rec_before_control: Option<Vec<Value>>,
    /// The last SetValue on this page typed into a stored row that already held an unsaved edit.
    pub typed_over_edit: bool,
    /// The row CurrPage.SaveRecord stored inside a control's validation: it becomes xRec once the SetValue returns.
    pub xrec_after_validate: Option<Vec<Value>>,
    /// The control validation step that runs now and what it asked of the page's xRec (`pages/validate_xrec.rs`).
    pub validate_step: Option<crate::pages::validate_xrec::ValidateStep>,
    /// Rec as it was when a page variable control started to validate; a change its OnValidate makes in code marks the row
    /// edited (`pages/dirty_step.rs`, al-runner issue 6669).
    pub rec_before_var_validate: Option<Vec<Value>>,
    /// An OnDrillDown turned MarkedOnly on for Rec without `CurrPage.Update`: the client still shows the rows of the view
    /// without MarkedOnly (testpage/ScDrillDownMarkedOnly.al, DrilldownWithoutUpdateListAndGoTo).
    pub marked_only_unshown: bool,
    /// The same OnDrillDown on a list WITH OnAfterGetRecord or OnAfterGetCurrRecord: what the page shows then is not pinned
    /// (corpus testpage/ScDrillDownMarkedOnly.al:408 covers only a page without them); every TestPage call
    /// but Close is refused until Close.
    pub marked_only_unpinned: bool,
    /// TestField.Lookup writes the text its OnLookup returned through the control's SetValue (`defer_lookup_refresh`).
    pub lookup_setting_value: bool,
    /// What a TestField.Lookup left for the next calls (`lookup_left.rs`).
    pub lookup_left: LookupLeft,
    /// The marked rows a list shows after an action turned MarkedOnly on, and the row the server read last (`marked_action.rs`).
    pub marked_action: MarkedAction,
    /// An action runs on a list whose Rec had MarkedOnly off: a refresh after it that finds MarkedOnly on holds the marked rows it
    /// read (`marked_rows_held`).
    pub marking_action: bool,
    /// The refresh after such an action took the marked rows it read as the rows the client holds.
    pub marked_rows_held: bool,
    /// An action left the list's view without rows (`empty_view_after_action`): while the page shows no row, its repeater
    /// controls read blank, page variables too.
    pub empty_after_action: bool,
    /// What a Decimal control shows on a list that a header field's filter left without rows. Ends in `drop_held`.
    pub emptied_list: super::validate_left_row::EmptiedList,
    /// While an action runs: the view of the page's record (filters, key and its ad-hoc fields, Ascending) as it was before
    /// the action, so the refresh inside the action can tell the view changed (al-runner issue 6381).
    pub view_before_action: Option<ActionView>,
    /// While an action runs: the end of the write log before the action (`temp_sheet_parts.rs` `action_stored_part_rows`).
    pub log_before_action: Option<crate::state::WriteLogMark>,
    /// An action runs on a list whose Rec had MarkedOnly on: a refresh after it that finds MarkedOnly off holds the rows it read.
    pub unmarking_action: bool,
    /// A marking OnDrillDown with CurrPage.Update(false) left Rec on another row of a list without row triggers, with a part, in a
    /// key other than the primary key: a field read before the next other call shows this row, the one shown before.
    pub shown_until_next_call: Option<Vec<Value>>,
    /// The primary key the last TestPage GoToKey or GoToRecord looked for (`marked_view_changed_by_move`).
    pub go_to_want: Option<Vec<Value>>,
    /// A marking OnDrillDown with CurrPage.Update(false) moved Rec off the shown row of a list in its primary key: a field read
    /// before the next move is refused (the page still shows the old row there; not built).
    pub marked_only_read_unbuilt: bool,
    /// An OnDrillDown turned MarkedOnly on and called `CurrPage.Update(false)` on a list in a key other than the primary key: the
    /// client still shows the row it stood on and refills its rows at the next GoToRecord (al-runner issue 6008). Holds the
    /// fields of Rec as the trigger left it; Rec shows the client's row until then.
    pub marked_refill_in_key: Option<Vec<Value>>,
    /// What a GoToKey that moved a list without OnAfterGetCurrRecord left for the next calls (`after_go_to_key.rs`).
    pub after_goto: AfterGoToKey,
    /// The view a part kept from its own `CurrPage.Update` asked by a control's OnValidate or an action of its host
    /// (`state/part_kept_view.rs`, `part_kept_view.rs`).
    pub part_kept_view: PartKeptView,
    /// What a part without a source table shows after its host moved (`part_shown_vars.rs`).
    pub shown_vars: crate::pages::part_shown_vars::ShownVars,
    pub hidden_ask: crate::pages::hidden_part_update::HiddenAsk,
    /// The fields of a part's Rec as its own OnOpenPage left them, from its open at its host's open (`open_parts`) until its
    /// first read (`sync_part`) or its close (`host_moved_part_rec.rs`).
    pub part_open_row: Option<Vec<Value>>,
    /// The refill of a part whose `CurrPage.Update(false)` a host control's OnValidate asked for (`part_refill_from_host.rs`).
    pub host_refill: crate::pages::part_refill_from_host::HostRefill,
    /// When the part last read its rows after a host control's OnValidate: its store change counter, and whether it stood
    /// below the first row, and how many calls the test had made on the host.
    pub reread_at_changes: Option<(u64, bool, usize)>,
    /// The parts' `CurrPage.Update` calls the host's OnAfterGetRecord made at the open read (`state/open_read_asks.rs`,
    /// `part_refill_at_open.rs`).
    pub open_read_asks: OpenReadAsks,
    /// The test's calls on the page and its parts since it opened, counted for the close after a part's second read at the
    /// open (`state/calls_after_open.rs`, `part_refill_at_open.rs`).
    pub calls_after_open: CallsAfterOpen,
    /// The fields of Rec before the value the test types into the page now, while that call runs (`pinned_shape.rs`).
    pub fields_typed_over: Option<Vec<Value>>,
    /// A list opened for edit over an empty view went back to its new-row line after an action stored one row through another
    /// variable: First then reads that row as the list reads it on open (corpus:"LT PnG Show Row"/QG_EmptyList_InsertViaOtherVariable_StepLog).
    pub empty_list_row_behind: bool,
    /// Rec's fields as the action that set `empty_list_row_behind` left them, before the list went back to its new-row line;
    /// set and taken with that flag (`empty_list_one_row.rs`).
    pub empty_list_rec_left: Vec<Value>,
    /// The action that set `empty_list_row_behind` did what the one-row pin's action did (`empty_list_one_row.rs`,
    /// `Session::one_row_action_pinned`); set and taken with that flag.
    pub empty_list_action_pinned: bool,
    /// The new-row line a header control's filter left the page on (`filter_new_line.rs`); every landing on a new-row line
    /// clears it (`land_on_new_line_staged`).
    pub filter_line: Option<crate::pages::filter_new_line::FilterLine>,
    /// An action put a list that showed stored rows on a row the client did not hold before it (an insert through Rec): what a
    /// move reads next is not pinned (corpus:"LT PnG Show Row"/NonEmptyListInsertViaRec `first-after` reads
    /// nothing, the Next after it reads the row it lands on twice); a move is refused.
    pub action_landed_on_new_row: bool,
    /// An action's filter landed the Card on another row: no landing starts after it (`card_action_start`). Cleared when the page
    /// opens again (`forget_flags_at_reopen`) and when it closes (`mark_closed`): a reopened variable is a fresh page.
    pub(in crate::pages) card_landed: bool,
    /// The test ran `Filter.SetFilter` on the page: no landing starts after it (`card_action_start`), and `CurrPage.Close()` in an
    /// action keeps the narrower path (`close_in_action_measured`). Cleared with `card_landed`.
    pub(in crate::pages) test_set_filter: bool,
    /// The action of a tree part that showed no row left rows and the part read them (al-vm `pages/part_tree_typed.rs`
    /// `land_empty_tree_part_after_action`); read and cleared by `action_invoke`.
    pub empty_tree_part_landed: bool,
    /// A refresh after a control's OnValidate changed a list's filters read more rows than a window holds: what the client holds
    /// then is not pinned, a move is refused (assumption validate-filter-refresh-window, al-runner issue 5914).
    pub validate_refresh_unheld: bool,
    /// The refresh after an action that changed the view of a list with OnFindRecord read more rows than a window holds: a
    /// move is refused (al-runner issue 6469).
    pub action_refresh_unheld: bool,
    /// The fields the page's server-side Rec still has after the test client moved onto a row it holds without running a read
    /// trigger (`Session::note_server_row_lag`): a procedure called through a held `Page` variable reads this row.
    pub server_lag: Option<Vec<Value>>,
    /// The key of the row a `Next` that started `server_lag` just moved onto, on the page `held_row_page_pinned` names, and
    /// the store's write mark then (`next_held_row_read`). Any other call on the page or its controls clears it.
    pub next_held_row: Option<(Vec<Value>, (i64, u64))>,
    /// A key write was ignored and no call since could show it (`stored_key_write.rs`): the next one marks the assumption.
    pub(in crate::pages) unseen_key_write: bool,
    /// The calls the test client made on the page since it opened, the running one last (`pinned_shape.rs`).
    pub test_calls: Vec<crate::pages::pinned_shape::TestCall>,
    /// The test made more calls than `test_calls` keeps.
    pub test_calls_overflow: bool,
    /// Whether the last First or Last that `first_last_stays.rs` checked on this top-level host with parts landed on the row
    /// the host stood on. Other calls leave it as it is: `host_before` reads it only when that First or Last was the test's
    /// first call on the host before the running one.
    pub first_last_stay: bool,
    /// The running First or Last got BC's host answer from `first_last_stays.rs` `stay_answer`; `first_last_stayed` takes it.
    pub stay_answered: bool,
    /// A Next of the test client on this page answered No since it opened (`first_last_stays.rs` `stay_answer_or_move`).
    pub next_answered_no: bool,
    /// The test's calls on this page that `host_moves_quiet_parts.rs` and `first_last_stays.rs` (the
    /// First between two served host moves) served as their cells measure them since it opened: a later call of a cell is
    /// served only after each one before it was.
    pub cells_calls_served: u8,
    /// The calls the test client made on the page and on its direct parts since it opened, in the order it made them, the
    /// running one last (`pinned_shape.rs`, `Session::part_steps`).
    pub tree_calls: Vec<crate::pages::pinned_shape::TreeCall>,
    /// `tree_calls` does not tell what happened to the page: more calls than it keeps, a call on a part of a part, or a write
    /// to the store between two calls (the test changed rows the page shows).
    pub tree_calls_unknown: bool,
    /// The store's write mark when the last call on the page or its parts ended; `None` before the first one ended.
    pub tree_calls_mark: Option<(i64, u64)>,
    /// The store when the last call on the page or its parts ended (`tree_gap.rs`).
    pub tree_call_end: Option<crate::pages::tree_gap::CallEnd>,
    /// The last of `tree_calls` runs now: noted by `note_tree_call`, not yet ended by `test_call_ended`.
    pub tree_call_running: bool,
    /// What the writes between two calls were (`tree_gap.rs`); `tree_calls_unknown` is set for each of them.
    pub tree_gap: crate::pages::tree_gap::TreeGap,
    /// Each distinct call the test client made since the open, for any number of calls (`state/tree_call_set.rs`).
    pub tree_call_set: TreeCallSet,
    /// Whether since then a call answered No or raised, a call was made on a part,
    /// or the test wrote to the store between two calls (`pinned_shape.rs`, `Session::test_calls_since_open_only`).
    pub tree_calls_eventful: bool,
    /// A ListPart that shows no row on a top-level List host landed in a cell BC was measured at: Rec holds the link values
    /// only inside a measured read (`empty_part_rec.rs`, `reading_empty_list_rec`).
    pub empty_list_landing: Option<crate::pages::empty_part_rec::EmptyListLanding>,
    /// The last measured step of a List host's CardPart FactBox around the new line (`list_factbox_new_line.rs`).
    pub factbox_line: crate::pages::list_factbox_new_line::FactboxLine,
    /// The calls the test made on this part since its own `Filter.SetFilter` read its rows again while the refresh of its own
    /// `CurrPage.Update` waits (`part_update_left_view.rs`).
    pub left_view_test_filter: crate::pages::part_update_left_view::TestFilterReread,
    /// The host step that ran when the part's own `CurrPage.Update` left its view (`RefreshRequest::update_left_view`;
    /// `part_update_left_view.rs` `note_part_update_left_view`).
    pub left_view_asked_by: crate::pages::part_update_left_view::HostStep,
    /// Since the step of `left_view_asked_by` the test only read values of this part: it stands on the row it held then.
    pub left_view_row_held: bool,
    /// A `CurrPage.Update` of the page's code asked for a save at least once (`Update()`, `Update(true)`).
    pub saving_update_asked: bool,
    /// On a host without a source table: the gate served a filter on its part (`pages/sourceless_host_filter.rs`), so the
    /// later calls on both are limited to the probes'.
    pub sourceless_filter_served: bool,
    /// The test wrote the blank line of the part of such a host, on the top page.
    pub blank_insert: Option<crate::pages::sourceless_host_filter::BlankInsert>,
    /// How far the test's calls since the open follow those probes, and the running call (on a part?), on the top page.
    pub probe_calls: crate::pages::sourceless_host_filter::ProbeCalls,
    pub probe_call: Option<(bool, crate::pages::pinned_shape::TestCall)>,
    /// The test's `SetValue` calls on this part since it opened (`part_update_left_view.rs` `note_test_write_on_part`).
    pub test_writes: Vec<crate::pages::part_update_left_view::TestWrite>,
    /// A measured step of `factbox_line` reads the part now: a part that finds no row runs OnAfterGetCurrRecord on the blank
    /// record (`list_factbox_new_line.rs`, `factbox_blank_landing`).
    pub factbox_blank_landing: bool,
    /// The test called `First()` on the page since it opened (`next_held_row_read`; set and cleared by `test_page_op_held`).
    pub first_since_open: bool,
    /// The static `Page.RunModal(0, Rec)` found the page from the table's LookupPageId.
    pub lookup_page_from_table: bool,
    /// Page triggers (the page's or an extension's) run on this page so far.
    pub triggers_run: u64,
    /// The row and view a list showed when the running action started (None outside an action): CurrPage.Close() in the action
    /// puts them back (`pages/close_in_action.rs`).
    pub action_shown_row: Option<Box<ShownRow>>,
    /// The action left another row (another primary key) in Rec: the list reads that row again from the table, unsaved values
    /// dropped (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_ThenClose `P.AGR(B,changed B);P.AGR(B,orig B)`).
    pub rec_moved_other: bool,
    /// CurrPage.Close() in the running action put the shown row back into Rec (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_CloseInAction): one more read follows the action.
    pub close_restored_row: bool,
    /// The read after the action gets the shown row from the table first (`pages/close_in_action.rs`).
    pub close_rereads_row: bool,
    /// What main did at the close the restore now serves: an unmeasured shape keeps that (`pages/close_in_action.rs`).
    pub close_main_did: MainClose,
    /// The running action's CurrPage.Close() is a measured one, on either path: the primary key of the shown row
    /// (`pages/close_in_action.rs`).
    pub close_measured: Option<Vec<Value>>,
    /// A card closed by its deleted row moved to another row and read it before OnQueryClosePage: the read of the row that
    /// follows a close in the action is not made for it (corpus:"LT Y89 Gone Single Move"/Y89_CA_Get_OpenEdit_3Row_delcur_last).
    pub gone_closed_on_row: bool,
    /// The close a deleted row forced on this page was refused, and the page then showed these values (and whether their row
    /// was stored): a later close that is refused while the page still shows them is served, also after another action
    /// (`pages/forced_close_events.rs`).
    pub forced_close_vetoed: Option<(Vec<Value>, bool)>,
    /// The action whose effects the page settles now (`settle_on_route`).
    pub action_route: ActionRoute,
    /// That veto came in the running action: the read of the page that follows an action is not made again.
    pub forced_close_vetoed_in_action: bool,
    /// The blank line of a top-level list took key filter values (a journal filtered to one template and batch, open on no row or
    /// after its only row went): its first line is numbered 10000 by AutoSplitKey, not 20000 (misc/lt-probes-needed-7/
    /// corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_DeleteNoUpdate_OnlyRow, corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_OpenOnNoRow `P.INSR(T1/B1/10000,typed)`).
    pub split_starts_low: bool,
    /// The parts read their rows for a host row a GoToKey walked past (pages/parts/QjPartPropagation.al:1183):
    /// on the target row they read again even when the host stayed on it.
    pub walk_synced_parts: bool,
    /// The FactBoxes of this temporary Worksheet read at a moment where one without a row reads a blank record
    /// (`temp_sheet_parts.rs`): on while the page opens over an empty table and while a First or Next moves it
    /// (`sheet_blank_landing`); a GoToKey sets it (`sheet_walk_measured`) and the next GoToKey clears it as it starts.
    pub sheet_walk: bool,
    /// xRec of a part that shows no row as it landed on its blank line: OnNewRecord sees it again on the part's Last() and New()
    /// (pages/parts/QjPartPropagation.al:1346 QL_PartLastNew_NoLines `x=3 x.ln=30000`, the row the part stood on
    /// for the host row before).
    pub empty_part_xrec: Option<crate::pages::part_held_row::HeldXRec>,
    /// The row a part on its blank line hands to the landing its host's move runs now (`part_held_row.rs`).
    pub held_row: Option<crate::pages::part_held_row::HeldRow>,
    /// The part stands on the blank line its Last() ran on a view without rows: a part without DelayedInsert and AutoSplitKey
    /// inserts that line at the first write to a field outside the key (corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_ThenType).
    pub blank_after_empty_last: bool,
    /// A list without the new-row line lost its only row to an action and stands on a blank Rec: a later action runs
    /// OnNewRecord and OnAfterGetCurrRecord again (corpus:"LT RM Ws Gone Row Tests"/RM_Ws_OpenEdit_DeleteAllUpdate_Twice).
    pub gone_blank_no_new_line: bool,
    /// What the built-in View and Edit left on a list without a card (`list_view.rs`).
    pub list_view: ListViewSwitch,
    /// The built-in View and Edit actions the test took from the variable, and the open each is bound to (`mode_actions.rs`).
    /// It survives Close and reopen; `Clear(P)` frees both.
    pub mode_actions: ModeActions,
    /// The test method the page last opened in (`PageClients::test_methods_started` at the open).
    pub opened_in_test_method: u32,
    /// Since the page opened, each `CurrPage.Update` its code asked (`part_find_again_at_open.rs`).
    pub updates_asked: u32,
    /// A sourceless part's Update served beside row triggers (`no_source_part_row_triggers.rs`).
    pub row_trigger_ask: bool,
    /// Each `CurrPage.SaveRecord` its code asked (`client_part_filters.rs`).
    pub saves_asked: u32,
    /// The header refill of the OnValidate running now, when the page stood in a measured shape before it (`header_refill.rs`).
    pub header_refill: Option<crate::pages::header_refill::HeaderRefill>,
    /// The client's place on this part after a host action moved `Rec` and replaced no filter (`client_part_filters.rs`).
    pub client_place: Option<crate::pages::client_part_filters::ClientPlace>,
    /// The part had exactly one `Update(false)` asked, before its first read at its host's open.
    pub asked_before_first_read: bool,
    /// The session opened this page's object before this open, noted as its parts are about to read.
    pub object_opened_before: bool,
    /// A list with the new-row line lost its only row to an action and stands on that line: its fields show the blank Rec's
    /// values, an Integer key 0 (corpus:"LT RM Ws Gone Row Tests"/RM_WsWithNew_OpenEdit_DeleteAllUpdate `shown after action = 0|`).
    pub gone_blank_shows_line: bool,
    /// The action's refresh just ran the new-row line of a list that lost its only row three times (`settle_after_action`); read
    /// by `post_left_other_key_settled` and cleared when the action ends (al-runner issue 7821).
    pub gone_new_line_settled: bool,
    /// A rule pinned for one scenario ran on this page or one of its parts, and the scenario does nothing after it but the
    /// calls `PinnedEnd` lets through: every other test call is refused (`Session::refuse_after_pinned_end`).
    pub pinned_end: Option<crate::pages::pinned_shape::PinnedEnd>,
    /// The log of the unlinked part this host, on no row, was served (`unlinked_part.rs`): a later mark on it refuses what
    /// would run its part code.
    pub unlinked_served_log: Option<usize>,
    /// The steps of the cells of `validate_view_refresh.rs` the test took on this page since it opened.
    pub validate_view: crate::pages::validate_view_refresh::ValidateView,
    /// `SetSelectionFilter` on the empty modal Worksheet answered once since the page opened
    /// (`empty_modal_worksheet_selection`); its pin makes one call.
    pub empty_selection_given: bool,
    /// `LookupMode(..)` ran in OnOpenPage, or changed it in OnInit, which runs once per variable (`closed_on_no_row.rs`).
    pub lookup_set_in_open: bool,
    /// `SetRecord` ran on the page variable after its page closed (`closed_on_no_row.rs`).
    pub set_record_after_close: bool,
    /// An action of this run left the page off the row it stood on, or closed it, where the page stayed on the row before the
    /// measured rule (`modal_after_action.rs`): the row it stayed on. What shows another value runs under the assumption.
    pub row_before_action: Option<EarlierRecord>,
    /// An action of this run took the row out of the view on a page no cell measures that for (`modal_after_action.rs`).
    pub left_row_unmeasured: bool,
    /// A `Run` of the page variable since its page last opened (`closed_on_no_row.rs`).
    pub ran_non_modal: bool,
    /// The fields of a part's Rec when the test's last SetValue on it began (`control_set_value`).
    pub row_before_write: Option<Vec<Value>>,
    /// The next first read of this part asks OnFindRecord `=>` instead of `=><` (`part_refresh_find_forward.rs`, al-runner
    /// issue 7820; `host_moved_part_rec.rs`, issue 10668); taken by `page_first_row`.
    pub part_refind_forward: bool,
    /// A List with Editable = false opened for view lost its only row to an action and shows no row: a later action is not
    /// pinned and is refused (corpus:"LT RM Ws Gone Row Tests" SH_ListViewNotEditable_, awaiting).
    pub gone_view_list: bool,
    /// The same for a List with Editable = false over a temporary source (`gone_read_only_temp_list`): a later action is built
    /// (al-runner issue 6664).
    pub gone_temp_list: bool,
    /// The part's link value failed its validation as the host opened: Last() answers No and reads nothing, a write raises
    /// TestRowNotFound (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors); anything else on the part is refused.
    pub link_validate_failed: bool,
    /// A `field()` entry of the part's link passed no filter, the host having none on its FlowFilter (`Session::link_filters`).
    pub link_flow_unfiltered: bool,
    /// The client's rows were read again from the row a list settled on after an action's filter left its row, with no row before
    /// it: First stays on that row and reads nothing (pages/list-order/AiListOrderTests.al:339, :373 `after_first` empty).
    /// Also set by the refresh of CurrPage.Update on a list with OnFindRecord and OnNextRecord that ends on the first row (:174,
    /// :203). Any TestPage call but First and a field read clears it.
    pub settled_first_row: bool,
    /// The caption was assigned while the page was not open: it stays for every later run of the variable.
    pub caption_assigned_closed: bool,
    /// A row with the new record's starting key was already stored when the draft started.
    pub draft_stored: bool,
    /// A page extension's OnInsertRecord answered false for the new row: the page goes on as if the row were stored, and the
    /// save of its next edit fails as the modify of a row that is not there (corpus:"LT UE Trigger Tests"
    /// NewRow_FirstExtensionAnswersFalse).
    /// The primary key of that row.
    pub insert_vetoed_by_ext: Option<Vec<Value>>,
    /// The new row of a card that its OnNewRecord inserted itself: the page still holds it as a new row
    /// (corpus:"LT CF Page Leads"/TryCloseNewCard, corpus:"LT CF Page Leads"/Card_OnNewRecordInserts_OpenNewSetClose, corpus:"LT CF Page Leads"/List_FlowFilterColumn_PageAndExtension Card_OnNewRecordInserts_OpenNewSetClose).
    pub new_row_inserted_by_trigger: bool,
    /// TestPage.OpenNew is reading the page's first row (cleared once it is read).
    pub test_opened_new: bool,
    /// The last open was the test's own `TestPage.OpenEdit`, `OpenView` or `OpenNew` (not a run by AL code).
    pub opened_by_test: bool,
    /// The built-in Edit or View action switched the page's mode since it opened (`switch_mode`).
    pub mode_switched_since_open: bool,
    /// The failure of the `New()` this page answered was the API denial of `pages/close_save_failed.rs` (`api_new_denied`),
    /// not an error of main's own checks.
    pub new_denied_by_rule: bool,
    /// OnInit of the page or of an extension wrote a filter of Rec (`Record::filter_generation` moved): no cell does, so the page
    /// keeps main's text for every read (`filter_reading_opened`).
    pub init_wrote_filters: bool,
    /// What the test did to the page since it opened, for the hand-on cells (`pages/hand_on_route.rs`).
    pub hand_on_move: super::hand_on_cells::HandOnMove,
    /// How many times the test invoked an action of the page since it opened: no page cell has a second Invoke
    /// (`pages/hand_on_cells.rs` `page_is_one_of`).
    pub hand_on_invokes: u32,
    /// The mode the page had before the first such switch since it opened; read only while `mode_switched_since_open`
    /// (`opened_in`).
    pub mode_before_switch: PageMode,
    /// What closed the page the last time (`None` before the first close, reset when the page opens). Decides what the
    /// page's code reaches through a part after the close (`pages/held_page_part.rs`).
    pub closed_by: Option<ClosedBy>,
    /// An error cleared this Page variable (`page_var_view.rs`, `clear_failed_page_var`): what it holds is the assumption's.
    pub cleared_by_error: bool,
    /// The page's last open ended on no row, the new-row line included. On a cleared variable: the run that cleared it opened the
    /// page there, ended there, and no `SetRecord` had handed the variable a row (`page_var_run_modal`).
    pub opened_on_no_row: bool,
    /// The last run ended where a corpus case pins the `Rec` the variable reads after the clear
    /// (`blank_rec_after_close_in_handler`).
    pub cleared_rec_pinned: bool,
    /// On a new row whose key fields were still blank, a field outside the key was typed.
    pub typed_before_key: bool,
    /// The page reached a state whose behavior is not pinned: every later call on it or its parts except Close is refused
    /// with this reason.
    pub unpinned_state: Option<String>,
    /// `RequestPage.Editable` and `RequestPage.LookupMode` of a request page, as its own code set them (al-vm reports.rs
    /// `request_page_member`).
    pub request_editable: bool,
    pub request_lookup_mode: bool,
    /// With `unpinned_state`: Close is refused too.
    pub unpinned_close: bool,
    /// An action failed on a control add-in call: the client reads the row again (OnAfterGetRecord, OnAfterGetCurrRecord) before
    /// the next call on the page (al-vm pages/actions.rs `read_row_after_add_in_error`).
    pub add_in_reread: bool,
    /// The row a new line was started below (`New()` on a stored row of a list): after the new row
    /// is saved, `Next()` goes to the row below that one, as the client's own row order has it.
    pub after_new: Option<Vec<Value>>,
    /// The store's write mark (`Session::write_mark`) when `New()` had started its line (OnNewRecord ran): a later write to the
    /// store before the line is inserted moves it (`code_inserted_extra.rs`, `code_inserted_new_line.rs`). Cleared with `after_new`.
    pub new_line_writes: Option<(i64, u64)>,
    /// The end of the noted Record writes when `New()` started its line; the rewrite gate of a code-inserted line uses the
    /// exact writes between this and the save. Cleared with `new_line_writes`.
    pub new_line_record_writes: Option<crate::state::WriteLogMark>,
    /// The client call that runs now (or the last one) saved the current row through `CurrPage.Update(true)` in page code;
    /// cleared at the start of every client call on the page except `New()` (al-vm pages/pageops.rs).
    pub saved_by_update: bool,
    /// `New()` started its line below a row `CurrPage.Update(true)` in page code saved in the call before (`saved_by_update`), the
    /// shape corpus:"PNL New Row Then Move"/TypeOneRowThenNewList pins (al-vm pages/leave_new_line.rs).
    pub after_new_by_update: bool,
    /// OnNewRecord or an OnNewRecordEvent subscriber changed a field value of the line `New()` started (`save_blank_line_update_true`).
    pub new_record_changed_line: bool,
    /// OnAfterGetCurrRecord on this blank new line called `CurrPage.Update(true)` (`part_new_row_update.rs`).
    pub blank_line_update_true: bool,
    /// `CurrPage.Update(false)` left this typed new line of a part on a Card host unstored (`refuse_call_beside_kept_line`).
    pub update_kept_line: bool,
    /// OnInit/OnOpenPage are running, and `CurrPage.Editable(false)` has been called in them.
    pub opening: bool,
    pub editable_off: bool,
    /// `editable_off` came from `CurrPage.Editable(false)` in OnInit/OnOpenPage (not from a preset): its effect depends on
    /// the open mode (see `PageOps::page_editable`).
    pub editable_off_in_open: bool,
    /// What `CurrPage.Editable(..)` set in the OnAction trigger that runs now: what page code reads back in the same trigger
    /// (corpus:page:"LT TC Curr List", corpus:"LT TC Bare Page Methods"/SetEditableFalse_BareMatchesCurrPage). A later action reads
    /// the page's own value again (corpus:"LT P82 CurrPage"/Editable_ReadInTrigger).
    pub editable_set_later: Option<bool>,
    /// The action control whose OnAction (`TestAction.Invoke`) is running, as invoked (an actionref is not resolved).
    pub running_action: Option<usize>,
    /// Controls given a value by `SetValue` since the page opened (a Decimal FlowFilter control at zero shows '' only
    /// while it is unset).
    pub set_controls: Vec<usize>,
    /// The key of the row the page's OnAfterGetRecord ran with last: what the page's variables hold was computed for that
    /// row (see `Session::control_value`).
    pub agr_row: Option<Vec<Value>>,
    /// The keys of every row OnAfterGetRecord ran with since the page opened.
    pub agr_rows: RowKeyed<()>,
    /// Per row of a repeater (its key): what the page variables its controls show held after the row's OnAfterGetRecord, and
    /// for the current row after OnAfterGetCurrRecord: (control index, value) (corpus:"LT QI RV Tests").
    pub row_vars: RowKeyed<RowVars>,
    /// Code of another page called a procedure of this page through a `Page` value since the page last noted `row_vars`
    /// (`row_var_outside_call.rs`).
    pub row_vars_behind_outside_call: bool,
    /// Per row of a repeater (its key): the page variables the Editable and Enabled expressions of its controls read, as the
    /// row's OnAfterGetRecord left them: (global slot, value) (writer RT's corpus:"LT RT Ed Tests").
    pub row_prop_vars: RowKeyed<RowVars>,
    /// The row OnAfterGetRecord ran with last (its fields after the trigger): the next OnAfterGetRecord sees it as xRec;
    /// `None` before the first fetch, when xRec is a blank row (corpus:"LT QI SP Tests"/QI_HostSaveRecord_ChangedValue `L.AGR(D1/10000|d1 l1 x=/0)`).
    pub agr_xrec: Option<Vec<Value>>,
    /// The row OnAfterGetCurrRecord ran with last: the next OnAfterGetCurrRecord sees it as xRec; `None` before the first,
    /// when xRec is a blank row with the single-value key filters (the part link) on it (corpus:"LT QI SP Tests"/QI_HostSaveRecord_ChangedValue
    /// `L.AGCR(D1/10000|d1 l1 x=D1/0)`, `U.AGCR(D1/10000 x=/0)`).
    pub agcr_xrec: Option<Vec<Value>>,
    /// The xRec OnAfterGetCurrRecord saw when it ran last on a stored row, as `agcr_xrec` held it (`part_new_row_others.rs`).
    pub agcr_saw_xrec: Option<Vec<Value>>,
    /// The row Rec stood on when OnAfterGetCurrRecord last started on a stored row (`marked_view_changed_by_move`).
    pub agcr_started: Option<Vec<Value>>,
    /// OnAfterGetCurrRecord ran last on a row that is not stored (a new row): the next one on a stored row sees the xRec the
    /// page holds (corpus:"LT PnG Show Row" EmptyListInsertViaRec `List.AGCR(,);List.AGR(NEW1,Created);...;
    /// List.AGCR(NEW1,NEW1)`).
    pub agcr_after_new: bool,
    /// A sibling part saved a row before a host SetValue and this unlinked part over the same table read it and shows it
    /// (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue `U.AGR(D1/30000 ...);U.AGCR(D1/30000 x=/0)`): the fields of the row it stands on.
    pub shows_sibling_save: Option<Vec<Value>>,
    /// A Provider part whose last read passed no row of its own (`provider_keeps_no_row`); every read of the part sets it again.
    pub provider_loaded_no_row: bool,
    /// A Provider part was filled, and its first fill passed no row: a later fill that passes none is another shape
    /// (`provider_update_reread.rs` `show_row_inserted_without_update`).
    pub provider_filled: bool,
    pub provider_empty_since_open: bool,
    /// A Provider part whose read after its `CurrPage.Update` found no row (`provider_update_reread.rs`).
    pub update_reread_no_row: bool,
    /// A linked part that shows no row finds its first row with OnFindRecord(`-`) as it fills again.
    pub find_first_after_no_row: bool,
    /// A linked part whose link was last built while its Provider passed no row (`link_without_provider_row`); every build of
    /// the link sets it again.
    pub link_names_no_row: bool,
    /// A linked part whose AL code ran without its link since it opened (`link_without_provider_row`).
    pub ran_without_provider_row: std::cell::Cell<bool>,
    /// A part: a TestPart call or a call on one of its fields reached it since its host opened.
    pub part_accessed: bool,
    /// A part: AL code took its page (`CurrPage.<part>.Page`) since its host opened (`open/load_lines_which.rs`).
    pub part_reached_by_code: bool,
    /// A part: how often AL code took its page since its host opened (`part_reread_after_host_rebuild.rs`).
    pub code_reaches: usize,
    /// What the test did on this page before `New()` (`new_row_focus.rs`).
    pub before_new: super::new_row_focus::BeforeNew,
    /// Set while New() left the focus in the new row and no other call followed: the focus of before (`new_row_focus.rs`).
    pub new_row_focus_was: Option<Option<usize>>,
    /// The row the SetValue after such a New() inserted (`new_row_focus.rs`).
    pub typed_new_row: super::new_row_focus::TypedRow,
    /// The control the SetValue that inserted that row typed into.
    pub typed_new_control: Option<usize>,
    /// What the test typed since its last move, `New()` or action (`expr_set_value.rs`).
    pub typed_since: super::expr_set_value::TypedSince,
    /// The focus has since moved to another control outside the key, where main inserts that row too.
    pub typed_row_inserted_on_main: bool,
    /// A part without a source table: its first call was served while its host held a typed edit and saved nothing. A save of
    /// the host keeps the mark.
    pub served_unsaved: bool,
    /// A part: its host's field validate was served by the part reload (`part_reads_again.rs`); a first field read on it
    /// saves nothing.
    pub host_write_served: bool,
    /// A host with two parts: the drilldown that showed its second part and the reload it left (`state/part_pass.rs`).
    pub part_pass: PartPass,
    /// A host that is a new, unsaved record while a part linked by a field shows rows of the blank key: only Close, OK, New()
    /// and a read of a host field are pinned for it, and a part field read or First that inserts it (pages/
    /// corpus:"LT DL Tests" QH_BlankRows_*).
    pub new_host_part_rows: bool,
    /// The measured New() skipped a linked ListPart's current-record callback. A second New() on that draft is unpinned.
    pub trapped_empty_part_skipped: bool,
    /// The measured SetValue of `trapped_card_blank_part.rs` ran on this host. The next save must assign a nonblank key.
    pub trapped_blank_part_edit: bool,
    /// New() on the request page of a report landed on a blank row that nothing stores (Y80_RX_New_*).
    pub request_new_blank: bool,
    /// A new host that a first part access stored (`new_host_part_access.rs`): a key typed afterwards runs its OnValidate,
    /// then the page shows and stores the old key again (corpus:"LT Y80 NH Tests" Y80_NH_*, a card or document host stored
    /// with its blank key; corpus PR 2048 and 2062 for a part without a link, a blank key or one the host's OnInsert assigned).
    pub host_stored_by_part_access: bool,
    /// A new host whose insert, tried by the first Visible() or Editable() of a part, failed and was swallowed (pages/parts/
    /// corpus:"LT DL Tests" R7031_*): only Close and Visible() or Editable() of its parts are pinned afterwards.
    pub part_insert_swallowed: bool,
    /// The save that the first call on a part of this host made failed and was swallowed (`part_save_swallowed.rs`
    /// `swallow_part_call_save`).
    pub part_save_swallowed: Option<SwallowedSave>,
    /// The control that had the focus when a call on a part stored this page's row, until the test types elsewhere: an edit in
    /// that same control is held until Close (`part_call_stores_pending.rs` `held_until_close`).
    pub saved_by_part_call: Option<SavedAtPartCall>,
    /// The save of this page's row that the first call on a part makes is running (`part_call_stores_pending.rs`). For a host's
    /// edit, a DB:RecordNotFound of its triggers, with the row still stored, is their own error (`draft.rs`).
    pub part_call_saving: Option<SavesAtPartCall>,
    /// A row New() started that the first call on a part without a link inserted (`new_host_part_access.rs`): only Close is
    /// pinned afterwards (corpus PR 2062 Route_*, RouteCall_ListPlus_*).
    pub new_row_stored_by_part_access: bool,
    /// A field outside the key was typed on that host row: its parts read their rows again (once is pinned).
    pub blank_key_edit_reread: bool,
    /// `P.Editable(false)` or `P.Editable := false` on a Page variable before it runs: the page
    /// opens non-editable (corpus:"Probe Page Variable Editable").
    pub editable_preset: Option<bool>,
    /// What `Editable(x)` on the Page variable last set; no run takes it. The answers without assumption
    /// trap-page-editable-preset come from it, and a mark is recorded only where the answer differs from those.
    pub variable_preset: Option<bool>,
    /// The preset the last run took (`take_editable_preset`): a run consumes `editable_preset`.
    pub open_preset: Option<bool>,
    /// The open that starts is a non-modal `Page.Run` of a Card (`begin_handled_run`): what its OnInit assigned to
    /// `CurrPage.Editable` stands. `editable_after_init` consumes it.
    pub oninit_editable_stands: bool,
    /// `CurrPage.Caption := x` (corpus:page:"TP Dynamic Caption Card"/OnOpenPage); reset when the page opens.
    pub caption: Option<String>,
    /// Where `caption` was set: the page's OnOpenPage or elsewhere (`state/caption_set.rs`); reset when the page opens.
    pub caption_set: CaptionSet,
    /// The pages shown by the part controls of this page: (control index, child page). Only parts
    /// that are in the control tree at open have one.
    pub parts: Vec<(usize, Rc<RefCell<PageState>>)>,
    /// The shown parts of the last run, kept when the page closed: the page's own code reaches them after the close
    /// (`pages/held_page_part.rs`). Hidden parts stay in `hidden_parts`.
    pub closed_parts: Vec<(usize, Rc<RefCell<PageState>>)>,
    /// Parts dropped at open because their `Visible` came out false: the page's own code still reaches them
    /// (`CurrPage.<Part>.Page`), the test client does not.
    pub hidden_parts: Vec<(usize, Rc<RefCell<PageState>>)>,
    /// Primary key of the stored row the cursor stood on when the current new row was started:
    /// the lower neighbour AutoSplitKey numbers it from (`None`: no such row).
    pub lower_key: Option<Vec<Value>>,
    /// The blank line the cursor stands on is the list's placeholder line (reached when the page opened or by moving onto it),
    /// not a line `New()` started: a `New()` from it burns one AutoSplitKey interval on it.
    pub placeholder_line: bool,
    /// The current new row was started by `New()` from the placeholder line: AutoSplitKey counts one interval more.
    pub split_burned: bool,
    /// The row a part read in another order numbered last with AutoSplitKey, and the number of the row the grid shows after it
    /// (`pages/split_key_view.rs`).
    pub split_view_last: Option<(Vec<Value>, Option<Value>)>,
    /// The part reads its row once more when its host closes (`read_part_rows_unsettled`), if the test's calls up to the close
    /// are the pinned ones (`unsettled_close_pinned`).
    pub reread_at_close: bool,
    /// `OnOpenPage` left filters in `FilterGroup(-1)`: the page dropped them from the rows it shows.
    pub or_group_dropped: bool,
    /// The filters in `FilterGroup(-1)` the record handed to the page carried, dropped before OnOpenPage.
    pub or_group_handed: Vec<al_builtins::filter::FieldFilter>,
    /// Fields whose page filter reads back as a text nothing pins (a SourceTableView `const(0D)`): a TestPage Filter read refuses.
    pub unpinned_filter_fields: Vec<usize>,
    /// Fields whose SourceTableView filter (one Enum member in `filter()`, an Option `const`) reads back as the member's number
    /// in a TestPage Filter read (`views::page_source_view`).
    pub view_number_fields: Vec<usize>,
    /// The record `Page.SetRecord` handed a page variable, shown when the page runs.
    pub set_record: Option<Rc<RefCell<RecordState>>>,
    /// The page is caught by a trap: `set_record` of the Page variable that ran it, and whether SetRecord alone gave it.
    pub trapped_set_record: Option<(Rc<RefCell<RecordState>>, bool)>,
    /// The trap caught the `Run()` of a Page variable in lookup mode (`catch_by_trap`).
    pub trapped_lookup: bool,
    /// The values of the record the page was given when it opened, by any route (`given_row_at_close.rs`).
    pub given_record: Option<al_builtins::record_fields::Fields>,
    /// What ran on the Page variable before this run that the cells of a denied open do not cover. RunModal: the variable had
    /// an instance or ran before. A Run a Trap() takes: code of the page left values in its Rec.
    pub unmeasured_before_run: bool,
    /// `Page.SetTableView` gave `set_record` its filters and order: a later `SetRecord` moves the position only
    /// (pages/currpage/PageVarSetRecordTableView.al:P157_List_SetTableViewThenSetRecord_*).
    pub set_view: bool,
    /// Which record the last SetRecord before the first run handed Rec, and what `CurrPage.Update` saved there.
    pub(in crate::pages) unopened: super::open::unopened_row::Unopened,
    /// What the Rec of a Page variable that never ran held beside the records it took on the assumption (`own_values`).
    pub(in crate::pages) unopened_own: Option<Vec<Value>>,
    /// SetRecord gave `set_record` its row after the last run: the next run of a kept form opens there (platform_close.rs).
    pub row_handed: bool,
    /// The line the page stands on was started by a `New()` call, not reached by moving onto the blank line.
    pub new_by_call: bool,
    /// How the page came onto the line not stored yet it stands on (`draft`), set by every entry to one, so it describes the
    /// current one (`array_element_editable.rs`).
    pub new_line_entry: crate::pages::array_element_editable::NewLineEntry,
    /// A `Page`-typed modal handler is running on this page: the page never opened, `GetRecord` and `SetRecord`
    /// read and write its Rec (corpus:"PS Modal Typed Probe").
    pub typed_handler: bool,
    /// The `Page`-typed handler that runs is a `[PageHandler]` of `Page.Run`, not a modal one.
    pub typed_run_handler: bool,
    /// The last `Page`-typed modal handler on this page called `SetRecord`: GetRecord after the run hands that record back.
    pub handler_set_record: bool,
    /// The page opened on a source table with no row to show (a card over an empty table): its Rec was never a stored row.
    pub never_stored: bool,
    /// For a part: the page that hosts it and the index of the part control on that page.
    pub host: Option<(std::rc::Weak<RefCell<PageState>>, usize)>,
    /// The instances of the page's extensions (extension object, instance): they share the page's
    /// `Rec`, `xRec` and `CurrPage`, and hold the extension's own variables.
    pub ext_instances: Vec<(usize, Rc<RefCell<Instance>>)>,
    /// A request page that `Report.RunRequestPage` opened: its OK confirms the parameters, whatever
    /// the report renders.
    pub parameters_wanted: bool,
    /// The parameters string a `Report.RunRequestPage(Id, Parameters)` hands the request page: loaded after its OnInit
    /// and before its OnOpenPage (corpus:"LT AQ Req Page Tests"/Seeded_OnInitSetsControl_HandlerReads).
    pub request_seed: Option<String>,
    /// The session's application areas when the page opened: controls whose area they do not
    /// enable are not on the page.
    pub areas: String,
    /// The marks of `areas` when the session had not set them itself ([`crate::Session::served_areas`]).
    pub areas_served: Option<al_builtins::assumptions::HitBits>,
    /// The permission sets the session held when the page opened (AccessByPermission is decided against them, ADR-062 stage 3).
    pub permission_roles: Vec<String>,
    /// The positions of the FlowFields whose page controls the session's permission sets leave off the page (ADR-062 stage 2).
    pub hidden_flowfields: Vec<usize>,
    /// OnInit has run on the current instance. BC constructs a page, and so runs OnInit, when a
    /// `Page` variable is first used, which may be a procedure call before it runs (corpus
    /// corpus:"POI Tests"/POI_SetterBeforeRunModal_RunsAfterOnInitAndSurvives);
    /// the open that follows must not run it again. The open consumes the flag.
    pub inited: bool,
    /// A page whose rowset OnFindRecord/OnNextRecord serve was refreshed: which row the client
    /// settles on is not modelled, so Rec-bound controls are not read until the cursor moves.
    pub stale: bool,
    /// `Page.RunModal(Id, Rec)` called as a statement: not a lookup (corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnNotUsed_WalkOnly),
    /// and whether `Rec` takes the row the page closed on is not pinned: a later use of `Rec` refuses when that row differs.
    pub statement_run: bool,
    /// `Page.RunModal(Id, Rec, Field)` with its return value used: a close by the platform after the handler returned hands the
    /// row back as an action does (corpus:"LT F3 RunModal Field"/Card_HandlerEditsOnly, corpus:"LT F3 RunModal Field"/List_HandlerDoesNothing).
    pub field_run: bool,
    /// The static `Page.RunModal` that runs the page got a record. Every pinned save error at the close of a static RunModal
    /// passes one (corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_TestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_Error_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_LastErrorCode, corpus:"MCS Modal Close Save Tests"/Card_CodeunitTestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/Card_Error_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/Worksheet_Error_HandlerEditReturns;
    /// corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerEditReturns_PageModifyRecordError, corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerEditReturns_PageModifyRecordError); without one such an error keeps the refusal.
    pub static_run_record: bool,
    /// A SetValue wrote a control bound to an expression on this page with no source table (an action after it is refused).
    pub expr_set_no_source: bool,
    /// The row the page left its new line for, until the next move (`code_inserted_new_line.rs`).
    pub code_inserted_row: Option<CodeInsertedRow>,
    /// Where the validation running now stands after `CurrPage.SaveRecord` or `CurrPage.Update(true)` left such a new line for its
    /// row (`code_inserted_new_line.rs`).
    pub code_inserted_save: CodeInsertedSave,
    /// The cell that left the new line runs code that is not a pinned page's, under the effect gate of
    /// `code_inserted_extra.rs`; its save notes it in `SavedView::extra`.
    pub code_inserted_extra: bool,
    /// Where the page with code stands before its new line lands on a row (`code_inserted_coded.rs`).
    pub coded_line: CodedLine,
    /// The value of the joined action Visible at the last call of the test while the steps of the page with code run, on a
    /// page where it may be true (`code_inserted_joined_visible.rs` `refuse_joined_visible_true`).
    pub coded_joined_visible: Option<bool>,
    /// Whose objects the page with code is, noted at its open (`coded_open_on_empty_view`).
    pub coded_objects: CodedObjects,
    /// The store's change counter when the page began to open (`open_page`): `coded_open_on_empty_view` tells by it whether
    /// OnOpenPage or a part's trigger wrote at the open.
    pub open_changes: u64,
    /// The last SystemModifiedAt stamp when the page began to open: a row whose SystemCreatedAt is not later was stored before
    /// it (`extra_coded_other_row_modified`).
    pub open_stamp: i64,
    /// A record was handed to the page at its open, in the primary key with no ad hoc sort order (`coded_view_sorted`).
    pub open_handed_primary: bool,
    /// Rec as the later SetValue of a page of the page-with-code shape with other code found it (`coded_typed_begins`): its
    /// save must find Rec's view so (`extra_code_typed_save`).
    pub coded_typed_view: Option<Box<RecordState>>,
    /// The store's change counter, write mark and last SystemModifiedAt stamp when that later SetValue began
    /// (`coded_typed_begins`): before its save, only rows of other tables inserted after this mark are measured.
    pub coded_typed_begin_at: Option<(u64, (i64, u64), i64)>,
    /// The store's change counter and the last SystemModifiedAt stamp when the later SetValue's `CurrPage.SaveRecord()` began
    /// (`extra_code_typed_save`): its Update tells by them which rows of other tables the code wrote since, and whether it
    /// inserted them (`extra_typed_other_writes_inserted`).
    pub coded_typed_save_at: Option<(u64, i64)>,
    /// The control's OnValidate that ran last on the page failed with an AL error in a shape the cells of
    /// ListNewLineExtraCodeCodedTableTriggers.al measure (`run_control_onvalidate`, read by `coded_error_measured`): before
    /// any `CurrPage.SaveRecord` or `CurrPage.Update`, after its table field stored the new line (:1269) or skipped its insert
    /// (:1684); or after one `CurrPage.SaveRecord` that saved a line the table field did not insert (:1674). It does not look
    /// at what the control wrote before the error: each kind of write is measured, rolled back with the error, the answer
    /// unchanged (review of al-runner PR 8840, 09:29Z): a row of another table inserted before the save (:2121, :2132) and
    /// after it (:2143), modified or deleted before it (:2176, :2187) and after it (:2220, :2231); Rec inserted when the table
    /// field skipped its insert, before the save (:2154) and after it (:2165); and the stored Rec modified or deleted (:2198,
    /// :2209).
    pub control_failed_as_measured: bool,
    /// The page control's own OnValidate while it runs (`code_inserted_new_line.rs` `run_control_onvalidate`).
    pub control_onvalidate: Option<ControlOnValidate>,
    /// What the triggers of control validations left behind since the page opened.
    pub validation_left: crate::pages::validation_left::ValidationLeft,
    /// `CurrPage.SaveRecord()` saved the row page code found from the new-row line through assumption
    /// `new-line-saverecord-found-row` in the running test call; taken when that call ends (`refresh_new_line.rs`).
    pub found_row_save_assumed: bool,
    /// A measured step failed on the untouched new-row line of an empty view since the page opened (`failed_step_blank.rs`
    /// `mark_failed_step_blank`): the index into the top page's `tree_calls` of that call. Cleared when the page opens
    /// (`forget_pinned_scenario`).
    pub failed_step: Option<usize>,
    /// The page shows the blank controls of `failed_step` now: set with the mark and each time the cursor arrives on the new-row
    /// line of an empty view while `failed_step` is set, cleared at every other arrival on the new-row line
    /// (`failed_step_arrives_on_new_line`); read only while the cursor is on that line.
    pub failed_step_blank: bool,
    /// What a control's OnValidate began with, for the refresh a `CurrPage.Update` in it asks for (`al-vm`
    /// `refresh_after_validate_filter`); taken by that refresh.
    pub filters_before_validate: Option<ValidateStart>,
    /// Page background tasks the page enqueued and the client has not run yet: (task id, codeunit id,
    /// parameters, the position of the `PageBackgroundTaskErrorLevel` member passed, if any), and the next task id.
    pub bg_tasks: std::collections::VecDeque<(i32, i32, Value, Option<i32>)>,
    pub bg_next_id: i32,
    /// What the page's expression controls showed when it last refreshed: (control index, value; `None` when the expression
    /// raised an error then). Only controls whose expression reads no record and runs no code that writes (al-vm
    /// `pages/shown.rs`, al-runner issue 5765).
    pub shown_exprs: Vec<(usize, Option<Value>)>,
    /// Per row of a list's repeater (its key): what each control of a function or an expression showed when the list read the
    /// row, after its OnAfterGetRecord: (control index, value; `None` when the expression raised an error then) (al-vm
    /// `pages/shown.rs` `note_row_exprs`).
    pub row_exprs: RowKeyed<RowExprs>,
    /// The same for the function controls of a page in a tree with parts: what each showed when its page last ran them for the
    /// row (al-vm `pages/fn_controls.rs`).
    pub fn_rows: RowKeyed<RowExprs>,
    /// The first repeated OnAfterGetRecord of the open read ran no function control (`fn_controls.rs`).
    pub fn_open_skipped: bool,
    /// The next OnAfterGetRecord runs no function control: the first of the two reads a list makes of the row it moves onto.
    pub fn_skip_agr: bool,
    /// `row_exprs` holds what the page shows: the list read its rows, and only pinned calls followed.
    pub row_exprs_live: bool,
    /// Since that refresh only events happened that are pinned to leave this page as it is.
    pub shown_current: bool,
    /// The kinds of unpinned events since that refresh (bits of al-vm `pages/shown.rs`).
    pub shown_doubts: u16,
    /// A `TestPage.Next` alone, or the `Previous` after it (`expr_set_value.rs`).
    pub next_mark: super::expr_set_value::NextMark,
    /// The first call since that refresh after which a read of an expression it does not keep is refused.
    pub shown_doubt_call: Option<&'static str>,
    /// The page was run by code and caught by `TestPage.Trap()`, not opened by the test (OpenView, OpenEdit, OpenNew).
    pub caught_by_trap: bool,
    /// How AL code ran the page the trap caught (`PageRunCall`); `None` for a run that is no `PageRun` (an action's RunObject)
    /// and for a page the test opened. Set and cleared where `caught_by_trap` is (`PageRun::catch_by_trap`, RunObject, the test's
    /// own opens).
    pub trapped_run: Option<super::page_run_close::PageRunCall>,
    /// What the page was when its last open ended (`post_left_new_line.rs`, `Session::note_open_end`).
    pub open_end: Option<crate::pages::post_left_new_line::OpenEnd>,
    /// The store's write mark when the page opened (`request_query_close.rs`: a handler that wrote to the store is not measured).
    pub open_writes: Option<(i64, u64)>,
    /// An OK or Cancel of a request page could not rename the row to the typed key, and OnQueryClosePage may have refused
    /// that close (`request_source_table.rs`).
    pub taken_key: Option<crate::pages::request_source_table::TakenKey>,
}

// The page instance holds `CurrPage`, which points back here: print only the facts.
impl std::fmt::Debug for PageState {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(
            f,
            "PageState(page {}, open {}, mode {:?})",
            self.object, self.open, self.mode
        )
    }
}

impl PageState {
    /// The marks of a part's open on the row its OnOpenPage left Rec on (`open/part_rec_row.rs`), cleared as the page
    /// opens.
    pub fn forget_moved_rec_open(&mut self) {
        self.part_rec_moved_by_onopenpage = false;
        self.part_view_set_by_onopenpage = None;
        self.part_order_reset = None;
        self.moved_reread_pending = false;
        self.part_opened_on_moved_rec = None;
    }

    /// What page code did to `CurrPage.Editable` in an earlier open, cleared as the page opens.
    pub fn forget_editable_set_by_code(&mut self) {
        self.editable_off = false;
        self.editable_off_in_open = false;
        self.editable_set_later = None;
    }

    /// What the page shows over its view: `Off` whenever the cursor stands on a row or the new-row line, so no reader sees a
    /// blank record behind a row (`blank_record.rs` table of states).
    pub fn no_row(&self) -> NoRow {
        if self.cursor == Cursor::None {
            self.no_row
        } else {
            NoRow::Off
        }
    }

    /// The page shows its blank record over a view that held rows when the test's last field or action call on it ended.
    pub(in crate::pages) fn blank_view_filled(&self) -> bool {
        self.blank_view_filled && self.no_row() == NoRow::Blank
    }

    /// A field or action call of the test on the page ended; `filled`: the page shows its blank record and the view holds rows.
    pub(in crate::pages) fn set_blank_view_filled(&mut self, filled: bool) {
        self.blank_view_filled = filled;
    }

    /// GoToKey of the test answers No on the blank record the page shows, also for a row stored since; not once the view held
    /// rows when a field or action call of the test ended.
    pub(in crate::pages) fn blank_go_to_key_no(&self) -> bool {
        self.blank_go_to_key_no && self.no_row() == NoRow::Blank && !self.blank_view_filled
    }

    pub(in crate::pages) fn set_blank_go_to_key_no(&mut self, no: bool) {
        self.blank_go_to_key_no = no;
    }

    /// Sets the state; a blank or held record is the page showing no row, with no draft.
    pub(in crate::pages) fn set_no_row(&mut self, v: NoRow) {
        self.blank_view_filled = false;
        self.blank_go_to_key_no = false;
        if v == NoRow::Off {
            self.blank_filled_rec = None;
        } else {
            self.cursor = Cursor::None;
            self.draft = false;
        }
        self.no_row = v;
    }

    /// A held error and the blank line of a list its filter left empty end where a row or a landing comes: the state goes `Off`.
    pub(in crate::pages) fn drop_held(&mut self) {
        self.emptied_list = Default::default();
        if self.no_row == NoRow::Held {
            self.no_row = NoRow::Off;
            self.held_dialog = false;
        }
    }

    /// Forget what a measured open over an empty view left; every open starts from none.
    pub fn reset_empty_open(&mut self) {
        self.empty_open_fields = None;
        self.empty_open_silent = false;
        self.empty_open_line_lookup = false;
    }

    /// Whether the page-with-code shape with other code is running its later SetValue's validation
    /// (`ListNewLineExtraCodeCodedSecondSetValue.al`).
    pub(crate) fn coded_typed_extra(&self) -> bool {
        self.coded_objects == CodedObjects::Extra
            && matches!(
                self.code_inserted_row.as_ref().map(|r| r.factbox),
                Some(FactboxStep::CodedTyped { .. })
            )
    }

    /// Sets `empty_list_row_behind` to `behind`, with Rec's fields as the action left them (`empty_list_rec_left`).
    pub(crate) fn set_row_behind(&mut self, behind: bool, rec_left: Vec<Value>, action_pinned: bool) {
        self.empty_list_row_behind = behind;
        self.empty_list_rec_left = rec_left;
        self.empty_list_action_pinned = action_pinned;
    }

    /// The page is one the test's own `TestPage.OpenEdit` opened, at the top level: not a page AL code ran that the test
    /// trapped or a handler got (`opened_by_test`), not a modal page, not a part. The entry condition of every rule whose pins
    /// all open with OpenEdit; another open keeps the earlier behavior or is refused there.
    pub(crate) fn test_open_edit(&self) -> bool {
        self.opened_by_test && self.mode == PageMode::Edit && !self.modal && self.host.is_none()
    }

    /// The same for the test's own `TestPage.OpenView`: the entry condition of a rule whose pins all open with OpenView.
    pub(crate) fn test_open_view(&self) -> bool {
        self.opened_by_test && self.mode == PageMode::View && !self.modal && self.host.is_none()
    }

    /// The built-in Edit or View action switches the page to `mode` (`Session::switch_mode`).
    pub(crate) fn switch_mode_to(&mut self, mode: PageMode) {
        if !self.mode_switched_since_open {
            self.mode_before_switch = self.mode;
        }
        self.mode = mode;
        self.mode_switched_since_open = true;
    }

    /// The test's `OpenEdit` of this page, then the built-in View action: the one switch a read-only host's cells make.
    pub(crate) fn switched_from_edit_to_view(&self) -> bool {
        self.open
            && self.opened_by_test
            && !self.modal
            && self.host.is_none()
            && !self.lookup
            && self.mode_switched_since_open
            && self.mode_before_switch == PageMode::Edit
            && self.mode == PageMode::View
    }

    /// The mode the page opened in, whatever the Edit or View action switched it to since.
    pub(crate) fn opened_in(&self) -> PageMode {
        if self.mode_switched_since_open {
            self.mode_before_switch
        } else {
            self.mode
        }
    }

    /// The same for the test's own `TestPage.OpenNew`.
    pub(crate) fn test_open_new(&self) -> bool {
        self.opened_by_test && self.mode == PageMode::New && !self.modal && self.host.is_none()
    }

    /// The page is a Page variable's `Run` after `SetTableView` and `SetRecord`, caught by `TestPage.Trap`, not modal: the
    /// trapped route of the probes whose cards open so (`no_row_part_served.rs`, `part_kept_view.rs`).
    pub(crate) fn trapped_run_after_view_and_record(&self) -> bool {
        self.caught_by_trap
            && !self.modal
            && self.trapped_run == Some(super::page_run_close::PageRunCall::VariableAfterSetTableViewAndSetRecord)
    }

    /// The page is the static `Page.Run(Id, Rec)` caught by `TestPage.Trap` (`PageRunCall::StaticWithRecord`), not modal.
    pub(crate) fn trapped_static_run_with_record(&self) -> bool {
        self.caught_by_trap
            && !self.modal
            && self.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord)
    }

    /// The page is the static `Page.Run(Id, Rec)` that no `TestPage.Trap` caught: a PageHandler answers it.
    pub(crate) fn handled_static_run_with_record(&self) -> bool {
        !self.caught_by_trap && !self.modal && self.page_run.as_ref().is_some_and(|r| r.is_static_with_record())
    }

    /// Whether this page was opened on one of the routes the page-event and page-procedure probes measure (corpus PRs
    /// 1798 and 1799) and is still as it opened: the test's own OpenView or OpenEdit; the static `Page.Run(Id, Rec)` caught
    /// by `TestPage.Trap` (`PageRunCall::StaticWithRecord`) or answered by a PageHandler; the static
    /// `Page.RunModal(Id, Rec)`, called as a statement, answered by a ModalPageHandler. On every route: no Edit or View
    /// action switched the mode since the open and the page is not, and never was, in lookup mode. Not OpenNew, a Page
    /// variable's run (SetRecord, SetTableView, LookupMode), a field argument or a RunModal whose result is used.
    pub(crate) fn opened_by_a_cell_route(&self) -> bool {
        self.cell_route().is_some()
    }

    /// Which of the routes of `opened_by_a_cell_route` opened this page, for a caller that serves only some of them;
    /// `None` when none did or the page is no longer as it opened.
    pub(crate) fn cell_route(&self) -> Option<CellRoute> {
        if !self.still_as_opened() {
            return None;
        }
        if self.opened_by_test && matches!(self.mode, PageMode::View | PageMode::Edit) {
            Some(CellRoute::TestOpen)
        } else if self.caught_by_trap && self.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord)
        {
            Some(CellRoute::TrappedStaticRun)
        } else if self.handled_static_run_with_record() {
            Some(CellRoute::PageHandlerStaticRun)
        } else if self.static_run_modal_with_record() {
            Some(CellRoute::StaticRunModal)
        } else {
            None
        }
    }

    /// The page is the static `Page.RunModal(Id, Rec)`, called as a statement, answered by a ModalPageHandler.
    pub(crate) fn static_run_modal_with_record(&self) -> bool {
        self.modal && !self.caught_by_trap && self.static_run_record_only && self.modal_run == ModalRun::Static
    }

    /// The page is open as it opened: no Edit or View action switched its mode since the open, and it is not, and never was,
    /// in lookup mode. The condition every route of the probes' cells shares (`opened_by_a_cell_route`,
    /// `opened_by_a_validate_cell_route`, and the OpenEdit arm of `Session::ext_validate_on_variable_assumed`).
    pub(crate) fn still_as_opened(&self) -> bool {
        self.open
            && !self.mode_switched_since_open
            && !self.lookup
            && self.lookup_kind == LookupKind::None
            && !self.lookup_page_from_table
    }

    /// Whether this page was opened on one of the routes the probe of a variable control's modify() validate triggers measures on
    /// a ListPlus page (corpus PR 1822, pages/extensions/ModifyVariableControlPageTypes.al:647-:867): the routes of
    /// `opened_by_a_cell_route`, the test's own OpenNew (:717), and the static `Page.RunModal(Id)` without a record, called as a
    /// statement, answered by a ModalPageHandler (:821). Every route is still as it opened: no Edit or View action since, and the
    /// page is not, and never was, in lookup mode.
    pub(crate) fn opened_by_a_validate_cell_route(&self) -> bool {
        self.opened_by_a_cell_route()
            || (self.still_as_opened() && (self.opened_new_by_test() || self.static_modal_without_record()))
    }

    /// Whether the test's own OpenNew opened this page (its mode is still New).
    pub(crate) fn opened_new_by_test(&self) -> bool {
        self.opened_by_test && self.mode == PageMode::New
    }

    /// Whether the static `Page.RunModal(Id)` without a record runs this page, not caught by a trap.
    pub(crate) fn static_modal_without_record(&self) -> bool {
        self.modal && !self.caught_by_trap && !self.static_run_record && self.modal_run == ModalRun::Static
    }

    /// Whether this page's rows were read only the way the probes' cells read them since it opened: the test client's
    /// reads, `First` (while no `Next` came before it) and `Next`, action invokes when `after_actions` (the page-event cells read their OnAfterGetRecord log
    /// after an action; the page-procedure cells hand nothing over after one), and no `CurrPage.Update` or `SaveRecord` of
    /// the page's own code (its `code_calls`, kept only while fewer than three). A `GoToKey`, `Previous`, `Last`, a filter
    /// set through the TestPage or any other call is not measured.
    pub(crate) fn rows_read_by_open_or_next(&self, after_actions: bool) -> bool {
        use crate::pages::pinned_shape::TestCall;
        use al_builtins::page_op::PageMethod;
        // `First` only while no `Next` came before it: the cells call First right after the open, then Next.
        let mut next_seen = false;
        !self.test_calls_overflow
            && self.code_calls.len() < 3
            && !self
                .code_calls
                .iter()
                .any(|m| matches!(m, PageMethod::Update | PageMethod::SaveRecord))
            && self.test_calls.iter().all(|c| {
                let first_after_next = next_seen && *c == TestCall::Page(PageMethod::First);
                next_seen |= *c == TestCall::Page(PageMethod::Next);
                !first_after_next
                    && (matches!(
                        c,
                        TestCall::Read
                            | TestCall::Page(PageMethod::First | PageMethod::Next)
                            | TestCall::Other(PageMethod::Value)
                    ) || after_actions && *c == TestCall::Other(PageMethod::Invoke))
            })
    }

    /// The cursor leaves the line `New()` started: `after_new` is taken and its write marks are cleared with it.
    pub(crate) fn take_after_new(&mut self) -> Option<Vec<Value>> {
        self.new_line_writes = None;
        self.new_line_record_writes = None;
        self.after_new.take()
    }

    /// A static `Page.Run` (`modal` false) or `Page.RunModal` of AL code runs the page; `record`: it got a record. A RunModal
    /// takes `static_run_modal` with the other arguments.
    pub(crate) fn static_run(&mut self, modal: bool, used: bool, record: bool, field: bool, from_table: bool) {
        self.static_run_record_only = record && !field;
        if modal {
            self.static_run_modal(used, record, field, from_table);
        }
    }

    /// An open starts: no `CurrPage.Editable` lock is left over. `true` when OnInit has still to run.
    pub(crate) fn begin_open_init(&mut self) -> bool {
        self.editable_off = false;
        self.editable_off_in_open = false;
        !std::mem::replace(&mut self.inited, true)
    }

    /// The `Editable` preset this run takes, leaving none for the next one (assumption trap-page-editable-preset).
    /// Marked where the taking is read: `editable_after_init`, `run_preset` and the Page variable's `Editable()`.
    pub(crate) fn take_editable_preset(&mut self) -> Option<bool> {
        // A RunModal leaves the value on the variable: its next RunModal opens locked again
        // (corpus PR 2550 (open), testpage/open-modes/: Seq_Dlg_ModalFalseThenReuse, Seq_Nav_ModalFalseThenReuse).
        let preset = if self.modal {
            self.editable_preset
        } else {
            self.editable_preset.take()
        };
        if preset.is_some() {
            self.open_preset = preset;
        }
        preset
    }

    /// The preset a Page variable hands to the TestPage that trapped its run: the variable keeps none and took none.
    pub(crate) fn hand_over_editable_preset(&mut self) -> Option<bool> {
        self.editable_preset.take()
    }

    /// The run that took a preset ended (`mark_closed`): the next open of this page has none
    /// (corpus-pr2511:"PAG OMa PresetsAndCreate", the Seq_Reuse* and Seq_SecondRun* cells).
    pub(crate) fn end_run_preset(&mut self) {
        self.open_preset = None;
    }

    /// The `Editable` given to this page before it opened (a Page variable, or the host for its part), still held or
    /// already taken by the open. Records no assumption: for a rule that only asks whether code set it.
    pub(crate) fn given_preset(&self) -> Option<bool> {
        self.editable_preset.or(self.open_preset)
    }

    /// `given_preset` for a reader that answers from the value.
    pub(crate) fn run_preset(&self) -> Option<bool> {
        let preset = self.given_preset();
        if preset.is_some() != self.variable_preset.is_some() {
            assume(Assumption::TrapPageEditablePreset);
        }
        preset
    }

    /// OnInit has run: the Editable set on the page variable before it ran applies now, and what OnInit assigned to
    /// `CurrPage.Editable` is forgotten (`open_editable` keeps that it happened). On a non-modal `Page.Run` of a Card
    /// with no preset it stands (assumption trap-page-editable-preset; a `TestPage.Open*` and a RunObject action forget it,
    /// corpus PR 2511 "PAG OMa PresetsAndCreate").
    pub(crate) fn editable_after_init(&mut self) {
        let stands = std::mem::take(&mut self.oninit_editable_stands);
        match self.take_editable_preset() {
            Some(on) => {
                self.editable_off = !on;
                self.editable_off_in_open = false;
            }
            None if stands => {}
            None => {
                self.editable_off = false;
                self.editable_off_in_open = false;
            }
        }
        let variable_alone = (self.variable_preset == Some(false), false);
        if (self.editable_off, self.editable_off_in_open) != variable_alone {
            assume(Assumption::TrapPageEditablePreset);
        }
        self.editable_set_later = None;
        self.open_editable = self.open_editable.after_init();
    }

    /// The text the test typed for the filter on field `field` of `rec`, while that filter is the test's: the one group 0 filter
    /// on the field is still the one the test's `TestFilter.SetFilter` set (page code did not replace or remove it).
    pub(crate) fn test_typed_filter(&self, rec: &RecordState, field: usize) -> Option<&str> {
        let typed = self.test_filters.iter().find(|t| t.field == field)?;
        let mut on = rec.filters.iter().filter(|f| f.field == field && f.group == 0);
        match (on.next(), on.next()) {
            (Some(f), None) if crate::records::same_expr(&f.expr, &typed.expr) => Some(&typed.text),
            _ => None,
        }
    }

    /// The test's `TestFilter.SetFilter` set `expr` on field `field` with `text` (`None`: it took the field's filter off).
    pub(crate) fn note_test_filter(&mut self, field: usize, typed: Option<TypedFilter>) {
        self.test_filter_named = Some(field);
        self.test_filters.retain(|t| t.field != field);
        if let Some((text, shown, expr)) = typed {
            self.test_filters.push(TestTypedFilter {
                field,
                text,
                shown,
                expr,
            });
        }
    }

    /// A static `Page.RunModal(Id [, Rec [, Field]])` runs the page: `used` says its return value is used, `record` that it
    /// got a record, `field` a field number, `from_table` that the id was 0 (the table's lookup page). Used, the page opens
    /// as a lookup (corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnNotUsed_WalkOnly, corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnInIf_WalkOnly).
    pub(crate) fn static_run_modal(&mut self, used: bool, record: bool, field: bool, from_table: bool) {
        self.modal_run = ModalRun::Static;
        if used {
            self.open_as_lookup(LookupKind::StaticRunModal);
        }
        self.lookup_page_from_table = from_table;
        self.static_run_record = record;
        self.statement_run = !used && record;
        self.field_run = used && record && field;
    }

    /// The platform runs the page as a lookup of `kind`: the static `Page.RunModal` whose return value is used, or a
    /// TableRelation lookup.
    pub(crate) fn open_as_lookup(&mut self, kind: LookupKind) {
        self.lookup = true;
        self.lookup_kind = kind;
        self.lookup_before_open_trigger = None;
    }

    /// Code called `CurrPage.Editable`, with either value, since the page opened.
    pub(crate) fn editability_set_by_code(&self) -> bool {
        self.editable_off
            || self.editable_set_later.is_some()
            || self.editable_set_after_open
            || self.open_editable != OpenEditable::Unset
    }

    /// `LookupMode(on)` called from AL, on the page variable or on `CurrPage`. A page the platform opened as a lookup
    /// (`open_as_lookup`) keeps its kind, also when its code switches the mode off.
    pub(crate) fn set_lookup_mode(&mut self, on: bool) {
        self.lookup = on;
        self.lookup_before_open_trigger = None;
        if self.lookup_kind == LookupKind::None {
            self.lookup_kind = LookupKind::Variable;
        }
    }

    /// The lookup mode a modal page was opened in. `CurrPage.LookupMode` in OnOpenPage does not change it
    /// (`modal_answer`); a call in any other trigger is not measured and still counts.
    pub(crate) fn opened_as_lookup(&self) -> bool {
        self.lookup_before_open_trigger.unwrap_or(self.lookup)
    }

    /// A page that was never opened. Every field starts at its type's default except these (`mode` and `cursor`
    /// name their starting variant with `#[default]`). A new field needs no line here.
    /// The page opens: what the rules pinned for one scenario noted on its last run is gone (`pinned_shape.rs`).
    pub(crate) fn forget_pinned_scenario(&mut self) {
        self.updates_asked = 0;
        self.asked_before_first_read = false;
        self.object_opened_before = false;
        self.test_calls = Vec::new();
        self.test_calls_overflow = false;
        self.unmeasured_new_line_call = false;
        self.moved_since_open = false;
        self.client_arrival = Default::default();
        self.first_last_stay = false;
        self.hand_on_move = Default::default();
        self.hand_on_invokes = 0;
        self.stay_answered = false;
        self.next_answered_no = false;
        self.test_filter_named = None;
        self.sourceless_filter_served = false;
        self.blank_insert = None;
        self.probe_calls = Default::default();
        self.probe_call = None;
        self.saving_update_asked = false;
        self.cells_calls_served = 0;
        self.tree_calls = Vec::new();
        self.tree_calls_unknown = false;
        self.tree_calls_mark = None;
        self.tree_call_end = None;
        self.tree_call_running = false;
        self.tree_gap = Default::default();
        self.tree_call_set = TreeCallSet::default();
        self.tree_calls_eventful = false;
        self.calls_after_open = CallsAfterOpen::default();
        self.fields_typed_over = None;
        self.validation_left = Default::default();
        self.open_end = None;
        self.empty_list_landing = None;
        self.factbox_line = Default::default();
        self.factbox_blank_landing = false;
        self.left_view_test_filter = Default::default();
        self.left_view_asked_by = Default::default();
        self.left_view_row_held = false;
        self.part_kept_view = Default::default();
        self.shown_vars = Default::default();
        self.test_writes = Vec::new();
        self.typed_key_dropped = false;
        self.pinned_end = None;
        self.unlinked_served_log = None;
        self.validate_view = Default::default();
        self.data_caption_at_open = false;
        self.data_caption_open_kept = None;
        self.ws_trigger_order = None;
        self.test_filters = Vec::new();
        self.filter_reading = Default::default();
        self.keep_editable_left();
        self.open_editable = OpenEditable::Unset;
        self.editable_set_after_open = false;
        self.close.refusal_if_query_raises = None;
        self.empty_selection_given = false;
        self.temp_ws_edit = None;
        self.temp_ws_preloaded = false;
        self.journal_stayed = false;
        self.failed_step = None;
        self.failed_step_blank = false;
        self.forget_code_inserted_line();
    }

    /// What `code_inserted_new_line.rs` noted when the page landed on the row its new line became is gone: the page opens or
    /// closes, or the validation that landed ended with an error.
    pub(crate) fn forget_code_inserted_line(&mut self) {
        self.refresh.forget_code_inserted_line();
        self.code_inserted_row = None;
        self.code_inserted_save = CodeInsertedSave::Off;
        self.code_inserted_extra = false;
        self.coded_line = Default::default();
        self.coded_typed_view = None;
        self.coded_typed_begin_at = None;
        self.coded_typed_save_at = None;
    }

    /// The page opens: the captions its controls and fields resolved on the last run are gone.
    pub(crate) fn forget_captions_at_open(&mut self) {
        self.control_captions = Vec::new();
        self.literal_field_caption_contexts.clear();
        self.literal_classes_at_open = LiteralClassesAtOpen::Unchecked;
        self.forget_field_captions();
    }

    /// The field captions of the last run are gone.
    pub(crate) fn forget_field_captions(&mut self) {
        self.field_captions = Vec::new();
        self.field_captions_opened = false;
        self.caption_dialogs_refused = false;
        self.caption_writes_checked = false;
        self.field_captions_settled = false;
        self.field_captions_row = None;
        self.field_captions_quiet = false;
        self.field_captions_pinned_move = false;
    }

    pub fn closed(object: u32) -> PageState {
        PageState {
            object,
            action_run: None,
            request_editable: true,
            bg_next_id: 1,
            ..Default::default()
        }
    }
}

/// What a `TestControl` stands for.
/// What page code assigned to `CurrPage.Editable` while the page opened (`PageState::open_editable`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum OpenEditable {
    /// No assignment.
    #[default]
    Unset,
    /// One assignment, in OnOpenPage, of this value.
    InOpenPage(bool),
    /// At most one assignment in OnInit, then any number in OnOpenPage: the OnInit value and the last OnOpenPage one.
    Assigned { init: Option<bool>, open: Option<bool> },
    /// More than one assignment in OnInit.
    Other,
}

impl OpenEditable {
    /// Page code assigns `on` while the page opens.
    pub(crate) fn assigned(self, on: bool) -> Self {
        let open = Some(on);
        match self {
            OpenEditable::Unset => OpenEditable::InOpenPage(on),
            OpenEditable::InOpenPage(_) => OpenEditable::Assigned { init: None, open },
            OpenEditable::Assigned { init, .. } => OpenEditable::Assigned { init, open },
            OpenEditable::Other => OpenEditable::Other,
        }
    }

    /// OnInit has run: what was assigned so far was assigned in it.
    pub(crate) fn after_init(self) -> Self {
        match self {
            OpenEditable::Unset => OpenEditable::Unset,
            OpenEditable::InOpenPage(on) => OpenEditable::Assigned {
                init: Some(on),
                open: None,
            },
            _ => OpenEditable::Other,
        }
    }
}

/// The text the test typed, what GetFilter reads instead of it, and the filter it set (`TestTypedFilter`).
type TypedFilter = (String, Option<String>, al_builtins::filter::FilterExpr);

/// A filter the test's `TestFilter.SetFilter` put on a field (`PageState::test_filters`).
#[derive(Debug, Clone)]
pub struct TestTypedFilter {
    pub field: usize,
    /// The text the test typed.
    pub text: String,
    /// What GetFilter reads instead of the filter's own text (`EnumText::Replace`).
    pub shown: Option<String>,
    /// The filter that text set (filter group 0).
    pub expr: al_builtins::filter::FilterExpr,
}

/// The steps of corpus:"PG6 AF Procedure Control"/RunBase a page whose open ran an AutoFormatExpression procedure has
/// made (`format_procedure.rs`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum FormatProcedureStep {
    /// No AutoFormatExpression procedure ran at the open.
    #[default]
    None,
    /// The open ran it.
    Opened,
    /// The GoToRecord after the open ran it.
    Landed,
    /// A SetValue of the format control followed, in mode Edit.
    Set,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ControlTarget {
    /// A control of the page by index into its control list.
    Control(usize),
    /// A built-in action: OK, Cancel, Yes, No, Edit, View.
    BuiltIn(String),
    /// `TestPage.Filter`.
    Filter,
}

#[derive(Debug)]
pub struct ControlRef {
    pub page: Rc<RefCell<PageState>>,
    pub target: ControlTarget,
    /// Set when `TestPage.GetField` or `TestPart.GetField` gave the handle (`get_field.rs`).
    pub by_id: Option<ById>,
}

/// What `TestPage.GetField` found by a control id (`get_field.rs`): a field control of the page; a field whose Value only the
/// cells measure (a page extension's field on BC 27, a field control on a Worksheet, a ListPlus or a CardPart a TestPart shows);
/// a part, a cuegroup, a fixed or a grid, whose field reads empty; an actionref, whose Value reads empty; or a RoleCenter's
/// field in a cuegroup, whose Value raises that it is not found.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ById {
    Field,
    ValueOnly,
    Empty,
    ActionRef,
    RoleCenterCue,
}

#[cfg(test)]
mod tests {
    //! Written against the code before ADR-072 step A (the state then lived in `al-builtins/src/value.rs`); the
    //! assertions are unchanged.
    use super::*;
    use al_builtins::value::RtType;

    fn st(v: &Value) -> &Rc<RefCell<PageState>> {
        match v {
            Value::TestPage(handle) => st_of(handle),
            other => panic!("not a TestPage: {other:?}"),
        }
    }

    #[test]
    fn a_declared_page_variable_holds_a_closed_page_of_its_object() {
        register_closed_page();
        for ty in [RtType::TestPage(5), RtType::Page(5)] {
            let v = Value::default_for(&ty);
            let s = st(&v).borrow();
            assert_eq!((s.object, s.open, s.ran, s.trapping), (5, false, false, false));
            assert!(s.host.is_none() && s.instance.is_none());
        }
        // Each variable has a page of its own; an array element too.
        let (a, b) = (
            Value::default_for(&RtType::TestPage(5)),
            Value::default_for(&RtType::TestPage(5)),
        );
        assert!(!Rc::ptr_eq(st(&a), st(&b)));
        let Value::Array(cells) = Value::default_for(&RtType::Array(vec![2], Box::new(RtType::TestPage(7)))) else {
            panic!("not an array");
        };
        let cells = cells.borrow();
        assert_eq!(st(&cells[0]).borrow().object, 7);
        assert!(!Rc::ptr_eq(st(&cells[0]), st(&cells[1])));
    }

    #[test]
    fn a_page_value_prints_the_facts_of_its_page_and_nothing_else() {
        register_closed_page();
        // `Value::identical` compares two handles by this text.
        let v = Value::default_for(&RtType::TestPage(5));
        assert_eq!(
            format!("{v:?}"),
            "TestPage(RefCell { value: PageState(page 5, open false, mode View) })"
        );
        let page = st(&v).clone();
        page.borrow_mut().open = true;
        let c = test_control(page.clone(), ControlTarget::Control(3));
        assert_eq!(
            format!("{c:?}"),
            "TestControl(ControlRef { page: RefCell { value: PageState(page 5, open true, mode View) }, target: Control(3), by_id: None })"
        );
        assert!(v.identical(&page_value(&page)));
        assert!(!v.identical(&Value::default_for(&RtType::TestPage(5))));
        // A page that is borrowed for writing while it is printed.
        let held = page.borrow_mut();
        assert_eq!(format!("{v:?}"), "TestPage(RefCell { value: <borrowed> })");
        drop(held);
    }

    #[test]
    fn a_page_value_holds_one_reference_to_its_page() {
        register_closed_page();
        // The page client counts the references to a page (`page_held_bindings.rs`, `pages/rows.rs`).
        let v = Value::default_for(&RtType::TestPage(5));
        assert_eq!(Rc::strong_count(st(&v)), 1);
        let page = st(&v).clone();
        assert_eq!(Rc::strong_count(&page), 2);
        let copy = v.clone();
        assert_eq!(Rc::strong_count(&page), 3);
        assert!(Rc::ptr_eq(st(&copy), &page));
        let again = page_value(&page);
        assert_eq!(Rc::strong_count(&page), 4);
        let c = test_control(page.clone(), ControlTarget::Filter);
        assert_eq!(Rc::strong_count(&page), 5);
        let c2 = c.clone();
        // A copy of a control handle shares the handle: no new reference to the page.
        assert_eq!(Rc::strong_count(&page), 5);
        drop((v, copy, again, c));
        assert_eq!(Rc::strong_count(&page), 2);
        drop(c2);
        assert_eq!(Rc::strong_count(&page), 1);
    }

    #[test]
    fn taking_the_page_out_of_a_value_moves_its_reference() {
        let page = Rc::new(RefCell::new(PageState::closed(9)));
        let Value::TestPage(handle) = page_value(&page) else {
            panic!("not a TestPage");
        };
        assert_eq!(Rc::strong_count(&page), 2);
        let taken = into_st(handle);
        assert_eq!(Rc::strong_count(&page), 2);
        assert!(Rc::ptr_eq(&taken, &page));
    }

    #[test]
    fn a_closed_page_starts_from_the_defaults_except_five_values() {
        // The five initial values that are not the type's default.
        let s = PageState::closed(9);
        assert_eq!(s.object, 9);
        assert!(s.request_editable);
        assert_eq!(s.bg_next_id, 1);
        assert_eq!(s.mode, PageMode::View);
        assert_eq!(s.cursor, Cursor::None);
        // Five of the others, one of each kind.
        assert!(!s.open);
        assert!(s.instance.is_none());
        assert!(s.window.is_empty());
        assert_eq!(s.triggers_run, 0);
        assert_eq!(s.areas, "");
    }
}

/// What the first row fill since the open did with the literal CaptionClass texts of the source table's fields
/// (`Session::resolve_literal_field_classes_at_open`).
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub enum LiteralClassesAtOpen {
    /// No row fill since the open yet.
    #[default]
    Unchecked,
    /// The page is not the pinned shape: `Caption()` takes main's path (`read_literal_field_caption`).
    Main,
    /// The open resolved them in field order through the session's translations; `Caption()` reads those while the session's
    /// caption context (`caption_context_revision`: language, bindings) is still this one.
    Resolved { revision: u64 },
}

/// Whose row the save at the first call on a part stores (`PageState::part_call_saving`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SavesAtPartCall {
    Host,
    Part,
}

/// The row a call on a part stored (`PageState::saved_by_part_call`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SavedAtPartCall {
    /// The control that had the focus.
    pub control: usize,
    /// The row was new: the call inserted it.
    pub inserted: bool,
}

/// The failure of the save that the first call on a part made, which BC swallowed (`part_save_swallowed.rs`).
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum SwallowedSave {
    /// Any error but a TestField one: the page and its parts store nothing any more. `part`: the control of the part whose row
    /// failed, `None` for the host's. `filter_set`: the test set a filter on the host since.
    Error {
        text: Rc<str>,
        part: Option<usize>,
        filter_set: bool,
    },
    /// A TestField error: only reads of the host's fields, and the test's end with the page left open.
    TestField,
}
