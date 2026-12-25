//! What a `FilterPageBuilder` holds: its caption and its filter controls, each with the record its
//! `[FilterPageHandler]` sees as a RecordRef (`al-vm/src/filterpage.rs` owns the behavior).

use crate::filter::FieldFilter;
use crate::value::{LibraryValue, RecordState};
use std::cell::RefCell;
use std::rc::Rc;

/// One control of a `FilterPageBuilder`: a name and the record whose filters it holds.
#[derive(Debug, Clone)]
pub struct FilterControl {
    pub name: String,
    /// Object index of the table the control was added with.
    pub table: u32,
    /// Shared between copies of the builder (corpus:"Test Filter Page Builder":
    /// FilterPageBuilder_Assignment_ViewOnCopyDoesReachOriginal).
    pub held: Rc<RefCell<HeldRecord>>,
}

/// The record of a [`FilterControl`] and what a later `RunModal` needs to know about it.
#[derive(Debug)]
pub struct HeldRecord {
    /// `None`: the handler left its RecordRef not open (`Close`, `Clear`).
    pub record: Option<Rc<RefCell<RecordState>>>,
    /// The RecordRef variable given to `AddRecordRef`.
    pub caller: Option<Rc<RefCell<LibraryValue>>>,
    /// Added by `AddRecord` or `AddRecordRef`, not by `AddTable`.
    pub by_record: bool,
    /// The filters the control was added with. `None`: an AddField filter, or a SetView on a record control, came after,
    /// and what a later run starts with is not measured.
    pub added: Option<Vec<FieldFilter>>,
    /// A handler left its RecordRef on another record buffer, or not open.
    pub moved: bool,
    pub last_run: Option<LastRun>,
}

/// How the last `RunModal` of a control ended.
#[derive(Debug)]
pub struct LastRun {
    pub answered: bool,
    /// The filters the handler left, when it changed them and left the sorting alone.
    pub left: Option<Vec<FieldFilter>>,
}

impl FilterControl {
    pub fn new(
        name: String,
        table: u32,
        record: Rc<RefCell<RecordState>>,
        caller: Option<Rc<RefCell<LibraryValue>>>,
        by_record: bool,
    ) -> Self {
        let added = Some(record.borrow().filters.to_vec());
        let held = HeldRecord {
            record: Some(record),
            caller,
            by_record,
            added,
            moved: false,
            last_run: None,
        };
        FilterControl {
            name,
            table,
            held: Rc::new(RefCell::new(held)),
        }
    }
}

/// What a `FilterPageBuilder` holds. An untouched one is `LibraryValue::Empty`.
#[derive(Debug, Clone, Default)]
pub struct FilterPageState {
    pub controls: Vec<FilterControl>,
    /// `None` until assigned: the getter then answers a default.
    pub caption: Option<String>,
}
