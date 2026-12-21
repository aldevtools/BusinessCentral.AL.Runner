//! What a host with two parts remembers for the part reload of `part_reload_on_write.rs`: the part a field's DrillDown showed
//! through `CurrPage.Update(false)`, and the reload of all parts that Update left for the next part call or host edit
//! (`PartPass`). Entry points: `PartPass`, field `PageState::part_pass` (on the host).

/// The two-part host's state between a drilldown that shows its second part and the call that runs the deferred reload.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct PartPass {
    /// The control of the part a field DrillDown showed through `CurrPage.Update(false)`.
    pub shown_by_drilldown: Option<usize>,
    /// Between the drilldown and the refresh it asked for: the refresh reads the shown part only.
    pub armed: bool,
    /// The refresh left a reload of all parts for the first part call or the next host edit.
    pub deferred: bool,
    /// The SetValue that is running first saved a typed row of a part (the saves are not statements of its validate).
    pub saved_first: bool,
}
