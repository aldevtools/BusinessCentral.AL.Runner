//! The start forms and report kinds of corpus PR 2136's twin cells (`corpus-pr2136:"LT RIT Twin Tests"`, ReportInherentTwins.al at
//! 7dd3814e1d) and `Kind::serves`, the one table of which form is served for which kind: only where a cell ran exactly that form on
//! a report of that kind, for each letter. The same table with its cells is `tests/suite/permission_report_inherent_matrix.rs`.

use super::report_features::Starts;

/// A start form a cell ran on a declaring report and on its twin (BC 29): the declaring report equals its twin.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum Twin {
    /// Static `Report.Run(Id, false)` (:3953, :4878, :5088, :6569-7339, :10771-11013, :12359).
    RunIdFalse,
    /// `UseRequestPage(false)` on a variable after a procedure of the report, the step of `VariableRun` (:10801, :12392).
    VariableUseRequestPageFalse,
    /// `Run()` of a variable after that procedure and step, once (:10801, :12392).
    VariableRun,
    /// The first use of a variable by a procedure, before OnInitReport: served for the kinds that serve `VariableRun`.
    FirstUse,
    /// Static `Report.SaveAs(Id, '', Xml, OutStream)`, result used (:2805, R1 to R4, C2, C3).
    SaveXml,
    /// The same with a RecordRef of a data item's table (R1 to R4, C2, C3, S1; R9 :13554, R8 :13674; an error :13614, :13734).
    SaveXmlRef,
    /// Static `SaveAs` to Xml into a stream, no RecordRef and the result dropped, of an RDLC report of `Kind::StaticSaveXmlPre`: the
    /// `DefaultLayout = RDLC; RDLCLayout = ...` pair (R9 states it, ReportInherentTwins.al :25727-:25728) and an OnPreReport trigger (R9
    /// :13871; an error raised in OnPreReport :13931). A report with a rendering section and an OnPreReport has no such cell and refuses.
    SaveXmlDropped,
    /// The same with the result dropped (S1 :12577; C2 :13344-:13434; R9 :13524; R8 :13644; an error in OnPreReport :13584, :13704).
    SaveXmlRefDropped,
}

/// The kind of report whose cells ran a start form (`Kind::of`).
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
    /// The same, with an OnPreReport trigger (`Starts::StaticSaveXml` is reached by the layout pair among others, and R9 states it): also
    /// the dropped result without a RecordRef. Further round 6 features of such a report rest on the chain (R1-R4 used, R9 dropped).
    StaticSaveXmlPre,
    /// The same with a temporary item at the top level: the RecordRef forms only (R8).
    StaticSaveXmlRef,
}

impl Kind {
    /// The kind of a report from what `report_features::covered` says of it.
    pub(in crate::reports) fn of(starts: Starts, processing_only: bool, no_item: bool, pre_report: bool) -> Self {
        match starts {
            Starts::StaticRun => Kind::StaticRun,
            Starts::VariableRun => Kind::VariableRun,
            Starts::StaticAndVariableRun => Kind::StaticAndVariableRun,
            Starts::StaticSaveXml if pre_report => Kind::StaticSaveXmlPre,
            Starts::StaticSaveXml => Kind::StaticSaveXml,
            Starts::StaticSaveXmlRef => Kind::StaticSaveXmlRef,
            Starts::Earlier if no_item => Kind::Pin,
            Starts::Earlier if processing_only => Kind::PoEarlier,
            Starts::Earlier => Kind::RdlcEarlier,
        }
    }

    /// Whether a cell ran `twin` on a report of this kind.
    pub(in crate::reports) fn serves(self, twin: Twin) -> bool {
        use Kind::*;
        matches!(
            (self, twin),
            (
                Pin | PoEarlier | RdlcEarlier | StaticRun | StaticAndVariableRun,
                Twin::RunIdFalse
            ) | (
                VariableRun | StaticAndVariableRun,
                Twin::VariableUseRequestPageFalse | Twin::VariableRun | Twin::FirstUse,
            ) | (RdlcEarlier, Twin::SaveXml)
                | (
                    StaticSaveXml | StaticSaveXmlPre,
                    Twin::SaveXml | Twin::SaveXmlRef | Twin::SaveXmlRefDropped
                )
                | (StaticSaveXmlPre, Twin::SaveXmlDropped)
                | (StaticSaveXmlRef, Twin::SaveXmlRef | Twin::SaveXmlRefDropped)
        )
    }
}
