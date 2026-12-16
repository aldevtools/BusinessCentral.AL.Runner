//! The start forms and the kinds of report of corpus PR 2136's twin cells (`corpus-pr2136:"LT RIT Twin Tests"`,
//! tests/al-language/permissions/report-substitute/ReportInherentTwins.al at 9da23f6361), and which form is served for which kind
//! (`Kind::serves`). One owner: a form is served for a kind of report only where a cell ran exactly that form on a report of that kind.
//! Every served row holds for each of the three letters (`InherentPermissions = X`, `InherentEntitlements = X`, both): the cells ran
//! all three and each equals its twin. The same table, with the cell of every served row, is
//! `tests/suite/permission_report_inherent_matrix.rs`; a widening of `Kind::serves` has to change that table.

use super::report_features::Starts;

/// The calls corpus PR 2136 measured in an UNRESTRICTED session on a declaring report and on its twin without the property (BC 29
/// only so far): in every cell the declaring report equals its twin. A start form is one value here.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum Twin {
    /// The static `Report.Run(Id, false)` (:3953-3973, :4878-4898, :5088-5108, :6569-7339, :10771-10791, :10832-10887, :10963-11013,
    /// :12359-12381).
    RunIdFalse,
    /// `UseRequestPage(false)` on a variable after a procedure of the report ran on it, the step of `VariableRun` (:10801-10821,
    /// :12392-12447).
    VariableUseRequestPageFalse,
    /// `Run()` of a variable after that procedure and that `UseRequestPage(false)`, once (:10801-10821, :12392-12447).
    VariableRun,
    /// The first use of a variable by a procedure of the report, before its OnInitReport or the procedure runs: served for the
    /// kinds that serve `VariableRun`.
    FirstUse,
    /// `Report.SaveAs(Id, '', Xml, OutStream)` static, the result used (:2805-2825, the cells R1 to R4, C2, C3).
    SaveXml,
    /// The same with a RecordRef, the result used (R1 to R4, C2, C3, S1).
    SaveXmlRef,
    /// The same with a RecordRef and the result dropped (S1 only, a report without a trigger; C2 and a report with OnPreReport are
    /// not measured yet: WAITING FOR THE CELLS, not pushed before they are in).
    SaveXmlRefDropped,
}

/// The kind of report whose cells ran a start form.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum Kind {
    /// ProcessingOnly, no data item: the Pin cells (:5088-5108).
    Pin,
    /// ProcessingOnly with data items and no feature of round 6 or 7: the PO cells (:4878-4898).
    PoEarlier,
    /// RDLC with the features of the earlier rounds: the Main cells and the feature cells FIA to FCB.
    RdlcEarlier,
    /// ProcessingOnly with a feature of round 6, run by `Report.Run` (P1, P3, P4, P5).
    StaticRun,
    /// ProcessingOnly with a public procedure alone (P2).
    VariableRun,
    /// ProcessingOnly with a public procedure and other features (C1).
    StaticAndVariableRun,
    /// RDLC with a feature of round 6 or 7, started by the static `SaveAs` to Xml (R1 to R4, C2, C3, S1).
    StaticSaveXml,
}

impl Kind {
    /// The kind of a report from what `report_features::covered` says of it.
    pub(in crate::reports) fn of(starts: Starts, processing_only: bool, no_item: bool) -> Self {
        match starts {
            Starts::StaticRun => Kind::StaticRun,
            Starts::VariableRun => Kind::VariableRun,
            Starts::StaticAndVariableRun => Kind::StaticAndVariableRun,
            Starts::StaticSaveXml => Kind::StaticSaveXml,
            Starts::Earlier if no_item => Kind::Pin,
            Starts::Earlier if processing_only => Kind::PoEarlier,
            Starts::Earlier => Kind::RdlcEarlier,
        }
    }

    /// Whether a cell ran `twin` on a report of this kind. `s1`: the report is the S1 report (`report_features::s1_shape`).
    pub(in crate::reports) fn serves(self, twin: Twin, s1: bool) -> bool {
        use Kind::*;
        match (self, twin) {
            (Pin | PoEarlier | RdlcEarlier | StaticRun | StaticAndVariableRun, Twin::RunIdFalse) => true,
            (
                VariableRun | StaticAndVariableRun,
                Twin::VariableUseRequestPageFalse | Twin::VariableRun | Twin::FirstUse,
            ) => true,
            (RdlcEarlier, Twin::SaveXml) => true,
            (StaticSaveXml, Twin::SaveXml | Twin::SaveXmlRef) => true,
            (StaticSaveXml, Twin::SaveXmlRefDropped) => s1,
            _ => false,
        }
    }
}
