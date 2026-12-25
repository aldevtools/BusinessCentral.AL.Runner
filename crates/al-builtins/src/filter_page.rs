//! What a `FilterPageBuilder` holds: its caption and its filter controls, each with the record its
//! `[FilterPageHandler]` sees as a RecordRef (`al-vm/src/filterpage.rs` owns the behavior).

use crate::value::{LibraryValue, RecordState};
use std::cell::RefCell;
use std::rc::Rc;

/// One control of a `FilterPageBuilder`: a name and the record whose filters it holds.
#[derive(Debug, Clone)]
pub struct FilterControl {
    pub name: String,
    /// Object index of the table the control was added with.
    pub table: u32,
    /// The record as it was added: a run after an answer of true sets its view again.
    pub added: Rc<RefCell<RecordState>>,
    /// The RecordRef variable given to `AddRecordRef`.
    pub caller: Option<Rc<RefCell<LibraryValue>>>,
    /// Shared with the `:=` copies of the builder (corpus:"Test Filter Page Builder":
    /// FilterPageBuilder_Assignment_ViewOnCopyDoesReachOriginal), so a move to another record reaches them. `None` after a
    /// handler left its RecordRef not open (`Close`, `Clear`): a copy made before stays open.
    pub held: Option<Rc<RefCell<HeldRecord>>>,
    /// This control came with a `:=` of its builder (`al-vm/src/filterpage.rs` `stored_copy`).
    pub copied: bool,
    /// A handler of a `:=` copy left its RecordRef not open: the control keeps its record, and a later run of this builder
    /// hands the handler a RecordRef that is not open.
    pub handle_closed: bool,
}

/// The record of a [`FilterControl`].
#[derive(Debug)]
pub struct HeldRecord {
    pub record: Rc<RefCell<RecordState>>,
    /// The record or its view comes from the assumption `filter-page-handler-record-ref`: each read carries its mark.
    pub assumed: bool,
}

impl HeldRecord {
    pub fn shared(record: Rc<RefCell<RecordState>>, assumed: bool) -> Option<Rc<RefCell<Self>>> {
        Some(Rc::new(RefCell::new(HeldRecord { record, assumed })))
    }
}

impl FilterControl {
    pub fn new(
        name: String,
        table: u32,
        record: Rc<RefCell<RecordState>>,
        caller: Option<Rc<RefCell<LibraryValue>>>,
    ) -> Self {
        let added = Rc::new(RefCell::new(record.borrow().copy_as_new_variable()));
        FilterControl {
            name,
            table,
            added,
            caller,
            held: HeldRecord::shared(record, false),
            copied: false,
            handle_closed: false,
        }
    }
}

/// What a `FilterPageBuilder` holds. An untouched one is `LibraryValue::Empty`.
#[derive(Debug, Clone, Default)]
pub struct FilterPageState {
    pub controls: Vec<FilterControl>,
    /// `None` until assigned: the getter then answers a default.
    pub caption: Option<String>,
    /// A `RunModal` of this variable answered true. A later answer of false, `Clear` and `:=` into the variable keep it, and a
    /// copy does not take it (`native/values.rs`, `al-vm/src/filterpage.rs` `stored_copy`).
    pub answered: bool,
    /// `FPB := FPB` emptied the controls ([`Self::assigned_to_itself`]): each read of the controls carries the mark of the
    /// assumption `filter-page-handler-record-ref`.
    pub emptied: bool,
    /// `ClearAll` or `Clear` of the holder kept the caption ([`Self::cleared_with_its_holder`]): reading it carries the mark of
    /// that assumption, until AL code assigns a caption.
    pub caption_kept: bool,
}

impl FilterPageState {
    /// What `Clear` leaves: no controls, the assigned page caption
    /// (corpus:"Test Filter Page Builder"/FilterPageBuilder_Clear_KeepsTheAssignedCaption), and that a run of the variable
    /// answered true (R_Clear_* of the assumption `filter-page-handler-record-ref`).
    pub fn cleared(&self) -> Self {
        FilterPageState {
            caption: self.caption.clone(),
            caption_kept: self.caption_kept,
            answered: self.answered,
            ..Default::default()
        }
    }

    /// What `ClearAll` in the object that holds the variable, and `Clear` of the record variable whose table holds it, leave: the
    /// same as `Clear` (E_* of the assumption `filter-page-handler-record-ref`).
    pub fn cleared_with_its_holder(&self) -> Self {
        FilterPageState {
            caption_kept: self.caption.is_some(),
            ..self.cleared()
        }
    }

    /// What `FPB := FPB` leaves, also by var: the same as `Clear` (W_Self_* of the assumption
    /// `filter-page-handler-record-ref`). A copy made before keeps its controls.
    pub fn assigned_to_itself(&self) -> Self {
        FilterPageState {
            emptied: self.emptied || !self.controls.is_empty(),
            ..self.cleared()
        }
    }
}
