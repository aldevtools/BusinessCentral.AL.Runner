/// Where the row a record variable holds came from, for assumption `by-value-validate-hand-on` (corpus PR 2060,
/// record/filters/ByValueHandOnView.al and ByValueHandOnTableProcedure.al). al-vm `records/row_source.rs` sets it after each
/// record method and whole-record write; a copy (`Record.Copy`, `:=`, a record passed by value, xRec) carries it, except a copy
/// of a page's Rec, which is [`RowSource::Unmeasured`]. A new variable holds [`RowSource::Measured`].
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum RowSource {
    /// A source a cell measures: no row yet, Get, FindLast, Find with '+', '-', '>' or '<', a whole record from such a row.
    #[default]
    Measured,
    /// A FindFirst or FindSet, or a Next with no count after one: the reads a cell moves with Next.
    Forward,
    /// Main's ordinary forward read, outside the single view measured by the counted Next cells.
    ForwardOutsidePair,
    /// Page xRec copies keep the general Validate hand-on, never evidence for a pair.
    PageXRec,
    /// As PageXRec, but main also measures a plain Next after this forward read.
    PageXRecForward,
    /// Only the paired Rec and xRec transfer in corpus PR 3027 measures this source.
    ValidationPair,
    /// The validation pair after a counted move from a forward read. Further Next calls keep that origin.
    ForwardValidationPair,
    /// None a cell measures (another Find, GetBySystemId, a Next after any other read, Delete). It
    /// stays until a measured read finds a row, or a Clear.
    Unmeasured,
}

impl RowSource {
    /// The paired validation transfer may compose the reads measured in corpus PRs 3027 and 3078.
    pub fn is_validation_pair(self) -> bool {
        matches!(self, Self::ValidationPair | Self::ForwardValidationPair)
    }

    /// A Rename or TransferFields may build a pair only from a non-page source.
    pub fn can_supply_pair(self) -> bool {
        matches!(self, Self::Measured | Self::Forward | Self::ForwardOutsidePair) || self.is_validation_pair()
    }

    /// Whether a cell measures the source for the general Validate hand-on.
    pub fn is_measured(self) -> bool {
        matches!(
            self,
            Self::Measured | Self::Forward | Self::ForwardOutsidePair | Self::PageXRec | Self::PageXRecForward
        )
    }
}
