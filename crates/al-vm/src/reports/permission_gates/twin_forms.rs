//! The start forms and report kinds of corpus PR 2136's twin cells (`corpus-pr2136:"LT RIT Twin Tests"`, ReportInherentTwins.al at
//! 7dd3814e1d, and `"LT RIT Twin10 Tests"`, ReportInherentTwins10Tests.al at 659d839750) and `Kind::serves`, the one table of which
//! form is served for which kind: only where a cell ran exactly that form on a report of that kind, for each letter. The same table with
//! its cells is `tests/suite/permission_report_inherent_matrix.rs`.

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
    /// Static `Report.SaveAs(Id, '', Xml, OutStream)`, result used (:2805, R1 to R4, C2, C3, Twin10 G1_S1 to G1_S10 SA).
    SaveXml,
    /// The same with a RecordRef of a data item's table (R1 to R4, C2, C3, S1; R9 :13554, R8 :13674; an error :13614, :13734; Twin10
    /// G1_S1 to G1_S10 SAR, G5_21 with a filter, the second key, descending and the last row :2813-:2933).
    SaveXmlRef,
    /// Static `SaveAs` to Xml into a stream, no RecordRef and the result dropped, of an RDLC report with an OnPreReport trigger: R9 (the
    /// layout pair, :13871; an error raised in OnPreReport :13931), R4's features with R9's OnPreReport (Twin10 G3_12_ok_NoRef_Dropped
    /// :2153, G3_12_err_NoRef_Dropped :2243) and a rendering section with R9's OnPreReport (G3_12b_ok_NoRef_Dropped :2333,
    /// G3_12b_err_NoRef_Dropped :2423). A report without OnPreReport has no such cell and refuses.
    SaveXmlDropped,
    /// The same with the result dropped (S1 :12577; C2 :13344-:13434; R9 :13524; R8 :13644; an error in OnPreReport :13584, :13704;
    /// a rendering section with OnPreReport, no error and an error: Twin10 G3_12b_ok_RecordRef_Dropped :2393, G3_12b_err_RecordRef_Dropped :2483).
    SaveXmlRefDropped,
}

/// What the cells ran of an RDLC report's request page (`report_features::request_page_measured`), besides what its `Kind` serves.
#[derive(Clone, Copy, PartialEq)]
pub(in crate::reports) enum Page {
    /// No RDLC request page (a report without one, or a ProcessingOnly report: its page has its own cells).
    Free,
    /// The page of FRP: `Run(Id, false)` (:7171) and the static SaveAs to Xml (:7201), nothing else.
    Frp,
    /// The page of G2_11c with OnQueryClosePage or a field trigger: `SaveAs` to Xml, with and without a RecordRef (:3917, :3947).
    Closing,
}

impl Page {
    pub(in crate::reports) fn serves(self, twin: Twin) -> bool {
        match self {
            Page::Free => true,
            Page::Frp => matches!(twin, Twin::RunIdFalse | Twin::SaveXml),
            Page::Closing => matches!(twin, Twin::SaveXml | Twin::SaveXmlRef),
        }
    }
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
    /// RDLC with a rendering section and no other feature, items at the top level over one table without a trigger: the RecordRef
    /// of a SaveAs as well (Twin10 G1_S1 to G1_S3 RN :1133-:1553).
    RdlcSiblings,
    /// RDLC with a rendering section whose one feature of round 6 is a local procedure: `Run(Id, false)` as well (Twin10 G2_11_RN_RUNW
    /// :3497, :3527), and the SaveAs forms of `StaticSaveXml` by the chain.
    RenderedLocal,
    /// ProcessingOnly with a feature of round 6, run by `Report.Run` (P1, P3, P4, P5).
    StaticRun,
    /// ProcessingOnly with a public procedure alone (P2).
    VariableRun,
    /// ProcessingOnly with a public procedure and other features (C1).
    StaticAndVariableRun,
    /// RDLC with a feature of round 6 or 7, started by the static `SaveAs` to Xml (R1 to R4, C2, C3, S1).
    StaticSaveXml,
    /// The same with a temporary item at the top level: the RecordRef forms only (R8).
    StaticSaveXmlRef,
}

impl Kind {
    /// The kind of a report from what `report_features::covered` says of it.
    pub(in crate::reports) fn of(starts: Starts, processing_only: bool, no_item: bool) -> Self {
        match starts {
            Starts::StaticRun => Kind::StaticRun,
            Starts::VariableRun => Kind::VariableRun,
            Starts::StaticAndVariableRun => Kind::StaticAndVariableRun,
            Starts::StaticSaveXml => Kind::StaticSaveXml,
            Starts::RenderedLocal => Kind::RenderedLocal,
            Starts::EarlierSiblings => Kind::RdlcSiblings,
            Starts::StaticSaveXmlRef => Kind::StaticSaveXmlRef,
            Starts::Earlier if no_item => Kind::Pin,
            Starts::Earlier if processing_only => Kind::PoEarlier,
            Starts::Earlier => Kind::RdlcEarlier,
        }
    }

    /// Whether a cell ran `twin` on a report of this kind. `pre_report`: the report has an OnPreReport trigger, which the cells of the
    /// dropped result without a RecordRef (R9, Twin10 G3_12, G3_12b) and of the dropped result with one on a rendering section (G3_12b) have.
    pub(in crate::reports) fn serves(self, twin: Twin, pre_report: bool) -> bool {
        use Kind::*;
        let dropped = pre_report
            && matches!(
                (self, twin),
                (RdlcEarlier | StaticSaveXml | RenderedLocal, Twin::SaveXmlDropped)
                    | (RdlcEarlier, Twin::SaveXmlRefDropped)
            );
        dropped
            || matches!(
                (self, twin),
                (
                    Pin | PoEarlier | RdlcEarlier | RdlcSiblings | RenderedLocal | StaticRun | StaticAndVariableRun,
                    Twin::RunIdFalse
                ) | (
                    VariableRun | StaticAndVariableRun,
                    Twin::VariableUseRequestPageFalse | Twin::VariableRun | Twin::FirstUse,
                ) | (RdlcEarlier | RdlcSiblings, Twin::SaveXml)
                    | (RdlcSiblings, Twin::SaveXmlRef)
                    | (
                        StaticSaveXml | RenderedLocal,
                        Twin::SaveXml | Twin::SaveXmlRef | Twin::SaveXmlRefDropped
                    )
                    | (StaticSaveXmlRef, Twin::SaveXmlRef | Twin::SaveXmlRefDropped)
            )
    }

    /// The two shapes cell 28 ran under a test method whose `[TestPermissions]` says Restrictive or NonRestrictive in a codeunit with
    /// `TestPermissions = Disabled` (Twin10 G5_28_Restrictive_* :3246, :3279, G5_28_NonRestrictive_* :3312, :3345): `SaveAs` to Xml, the
    /// result used, of an RDLC report with the layout pair, an item and an OnPreReport; `Run(Id, false)` of a ProcessingOnly report
    /// without an item. Every other form refuses under such a method.
    pub(in crate::reports) fn serves_under_method_attribute(
        self,
        twin: Twin,
        pre_report: bool,
        post_report: bool,
    ) -> bool {
        matches!(
            (self, twin, pre_report, post_report),
            (Kind::StaticSaveXml, Twin::SaveXml, true, _) | (Kind::StaticRun, Twin::RunIdFalse, true, true)
        )
    }
}
