//! Opening, closing, tree repeaters, landing on a row and part links of a page (`Session` methods).
//!
//! Opening and closing a page, rows loaded on open. Submodules: `page_open`, `close`, `empty_view_open`, `first_row_which`, `item_start`, `landing`,
//! `or_group`, `part_links`, `record_refusals`, `saved_row`, `temp_list_key`, `tree`, `unlinked_part`, `values`. Entry
//! points: `page_open`, `open_page_as` (page_open.rs), `page_close`, `close_with` (close.rs).

use super::*;

mod caller_slots;
pub(crate) use caller_slots::written_by_routine;
mod close;
mod empty_view_open;
mod factbox_line;
use factbox_line::on_factbox_line;
pub(in crate::pages) use factbox_line::opened_on_factbox_line;
mod failed_link;
pub(in crate::pages) use failed_link::{
    refuse_rows_after_filter_beside_failed_link, refuse_unmeasured_beside_failed_link,
};
mod first_find_body;
mod first_row_which;
pub(crate) use first_row_which::FirstRowLanding;
pub(in crate::pages) use first_row_which::Forward;
mod handed_moved;
mod host_typed;
pub(in crate::pages) use host_typed::beside_unvalidated_line;
mod item_start;
mod landing;
pub(in crate::pages) use landing::{Landing, StampXRec};
mod modal_card_find;
mod or_group;
mod page_open;
mod part_links;
mod part_rec_row;
mod plain_first;
mod query_close_unhandled;
mod record_refusals;
mod repeater_new_line;
mod saved_row;
mod static_lookup_row;
mod unlinked_part;
pub(in crate::pages) use repeater_new_line::RepeaterLine;
pub(crate) use saved_row::SavedRow;
mod temp_list_key;
mod temp_navigate_new;
mod temp_ws_preloaded;
pub(in crate::pages) use temp_ws_preloaded::TempWsEdit;
mod tree;
mod tree_var;
mod values;
pub(in crate::pages) use values::HANDLER_ERROR;
pub(crate) use values::{ExtClose, Saved, Taken};
mod values_test_end;
pub(crate) use values_test_end::TestEndValues;
pub use values_test_end::{FunctionRunner, PageValuesCheckpoint};

/// The filter group of the cut that hides the rows below indentation 0 of a tree repeater.
pub(super) const TREE_GROUP: i32 = 6;

/// A tree's cut taken off the page's Rec while the page's AL code runs (`hide_tree_cut`), with the view and the row Rec had then.
pub(super) struct TreeCut {
    cut: Vec<al_builtins::filter::FieldFilter>,
    view: super::actions::ListView,
    key: Option<Vec<Value>>,
}
