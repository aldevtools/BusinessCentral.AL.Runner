//! Whether the Labels block has a measured order when two or more extensions add caption labels or labels.
//!
//! Apps without a dependency path, one label and no caption label in each extension: the extensions' order
//! (corpus:"RPT Order Rule Tests"/OrderRule_Labels). The other apps of `ir::Report::several_extension_labels`: the same order
//! (assumption `report-ext-independent-app-order`). Any other two are refused when the dataset is written.

use al_builtins::assumptions::{Assumption, assume};

/// The reason the order of the labels is not pinned, for `Dataset::finish`.
pub(super) fn unpinned(report: &al_ir::Report, contributing: usize, one_label_each: bool) -> Option<String> {
    if contributing <= 1 || (one_label_each && report.independent_extension_apps) {
        return None;
    }
    if one_label_each && report.several_extension_labels {
        assume(Assumption::ReportExtIndependentAppOrder);
        return None;
    }
    Some("a report with two extensions that add caption labels or labels (their order is not pinned)".to_string())
}
