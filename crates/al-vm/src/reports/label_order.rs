//! Whether the Labels block has a measured order when two or more extensions add caption labels or labels.
//!
//! One label and no caption label in each extension: the labels follow the extensions' order, whatever the number of apps
//! (al-sema `lower/ext_order.rs`). Pinned for apps without a dependency path, one extension each
//! (corpus:"RPT Order Rule Tests"/OrderRule_Labels); else assumption `report-ext-independent-app-order` (corpus pull request
//! 2134, TwoApps_*_Labels to DependencyPath_A2B2D1_Labels). Any other two are refused when the dataset is written.

use al_builtins::assumptions::{Assumption, assume};

/// The reason the order of the labels is not pinned, for `Dataset::finish`.
pub(super) fn unpinned(report: &al_ir::Report, contributing: usize, one_label_each: bool) -> Option<String> {
    if contributing <= 1 {
        return None;
    }
    if !one_label_each {
        return Some(
            "a report with two extensions that add caption labels or labels (their order is not pinned)".to_string(),
        );
    }
    if !report.independent_extension_apps {
        assume(Assumption::ReportExtIndependentAppOrder);
    }
    None
}
