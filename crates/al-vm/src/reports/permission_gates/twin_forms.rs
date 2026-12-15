//! The start forms and the kinds of report of corpus PR 2136's twin cells (`corpus-pr2136:"LT RIT Twin Tests"`,
//! tests/al-language/permissions/report-substitute/ReportInherentTwins.al at 9da23f6361), and which form is served for which kind and
//! letter (`Kind::serves`). One owner: a form is served for a kind of report only where a cell ran that form on a report of that kind,
//! for the letters that cell ran. The same table, with the cell of every served row, is `tests/suite/permission_report_inherent_matrix.rs`;
//! a widening of `Kind::serves` has to change that table.

use crate::reports::report_features::Starts;

/// `Report.Run` or `Report.RunModal`.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum RunMode {
    Run,
    RunModal,
}

/// The arguments of a static `Report.Run` or `Report.RunModal`: the id alone, `(Id, false)`, `(Id, false, false)` and
/// `(Id, false, false, Rec)`.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum RunArgs {
    Id,
    IdFalse,
    IdFalseFalse,
    IdFalseFalseRec,
}

/// The calls corpus PR 2136 measured in an UNRESTRICTED session on a declaring report and on its twin without the property (BC 29
/// only so far): in every cell the declaring report equals its twin. A start form is one value here, the mode and the arguments of a
/// Run included, because a cell ran one report with one form.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum Twin {
    /// `Report.Run` and `Report.RunModal` by id with these arguments (:2602-2775, :3953-4123, :4747-5138, :10771-11013, :12359).
    Static(RunMode, RunArgs),
    /// `Run` and `RunModal` of a variable (:2656-2775). `prepared`: a procedure of the report ran on the variable before (P2, C1).
    Variable { mode: RunMode, prepared: bool },
    /// The first use of a variable by a procedure of the report, before its OnInitReport or the procedure runs: served wherever a
    /// variable start is.
    FirstUse,
    /// `Report.Execute(Id, '')` static (:2785).
    Execute,
    /// `Report.Execute(Id, Params)` static without a RecordRef (:4183, :7508-:7528; ProcessingOnly :5058-5078).
    ExecuteParams,
    /// `Report.Execute(Id, '', Rec)`, a RecordRef without parameters (:7478-:7498).
    ExecuteRef,
    /// `Report.Execute(Id, Params, Rec)`, filtered or not (:7538-:7588).
    ExecuteParamsRef,
    /// `Execute(Params)` on a variable (:4193).
    ExecuteVariable,
    /// SaveAs to Xml or Pdf, static and variable (:2805-2915).
    SaveXmlOrPdf,
    /// `Report.SaveAs(Id, '', Xml, OutStream)` static, the result used (:2805-2825 and the cells R1 to R4, C2).
    SaveStaticXml,
    /// `Report.SaveAs(Id, '', Xml, OutStream, RecordRef)` static, the result used (X alone :4233; every letter on the reports of the
    /// cells R1 to R4 and C2).
    SaveStaticXmlRef,
    /// The same with the result of `SaveAs` dropped, the RecordRef made from a Variant by a helper codeunit (S1_Plain, every letter).
    SaveStaticXmlRefDropped,
    /// SaveAs to Html, Word or Excel, static and variable (:2925-2975).
    SaveOther,
    /// SaveAs by id to a stream with parameters (Pdf, :4223), X alone.
    SaveWithArgs,
    /// `SetTableView` on a variable, as the step of the cells that run the variable after it (:4133-4173, :4998-5048; X alone :3018).
    SetTableView,
    /// `UseRequestPage(Value)` on a variable, as the step of the cells that run the variable after it (:3028, :4133-4173, :4998-5048,
    /// P2 and C1 after the procedure; X alone :3048).
    UseRequestPageSet,
    /// `RunRequestPage` static with the id alone, of a variable, of a variable with parameters (:2986-3008).
    RunRequestPage,
    /// `ObjectId` of a variable (:3038).
    ObjectId,
    /// `UseRequestPage` read on a variable (:3048).
    UseRequestPage,
    /// `WordXmlPart`, static and variable (:3058-3068).
    WordXmlPart,
    /// `RdlcLayout`, `WordLayout`, `ExcelLayout`, static and variable (:3078-3128).
    Layout,
    /// `DefaultLayout`, static (:3138).
    DefaultLayout,
    /// `Language` and `FormatRegion` of a variable (:3158).
    LanguageOrRegion,
}

/// Which of the properties a report declares, as the twin cells name them.
#[derive(Clone, Copy, PartialEq)]
pub(in crate::reports) enum Letter {
    /// `InherentPermissions = X` alone.
    X,
    /// `InherentEntitlements = X` alone.
    E,
    /// Both, each `X`.
    B,
}

/// The kind of report whose cells ran a start form.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(in crate::reports) enum Kind {
    /// ProcessingOnly, no data item: the Pin cells (:5088-5138).
    Pin,
    /// ProcessingOnly with data items and no feature of round 6 or 7: the PO cells (:4747-5078).
    PoEarlier,
    /// RDLC with the features of the earlier rounds: the Main cells and the feature cells FIA to FCB.
    RdlcEarlier,
    /// ProcessingOnly with a feature of round 6, run by `Report.Run` (P1, P3, P4, P5).
    StaticRun,
    /// ProcessingOnly with a public procedure alone (P2).
    VariableRun,
    /// ProcessingOnly with a public procedure and other features (C1).
    StaticAndVariableRun,
    /// RDLC with a feature of round 6 or 7, started by the static `SaveAs` to Xml (R1 to R4, C2, S1).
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

    /// Whether a cell ran `twin` on a report of this kind with this letter. `init_quits`: the report's OnInitReport quits (FIQ).
    pub(in crate::reports) fn serves(self, twin: Twin, letter: Letter, init_quits: bool) -> bool {
        use RunArgs::{Id, IdFalse, IdFalseFalseRec};
        let run = RunMode::Run;
        match (self, twin) {
            (Kind::Pin, Twin::Static(_, IdFalse)) => true,
            (Kind::PoEarlier, Twin::Static(_, Id | IdFalse | IdFalseFalseRec)) => true,
            (
                Kind::PoEarlier,
                Twin::Variable { .. } | Twin::SetTableView | Twin::UseRequestPageSet | Twin::ExecuteParams,
            ) => true,
            (Kind::StaticRun, Twin::Static(m, Id | IdFalse)) => m == run,
            (Kind::VariableRun, Twin::Variable { mode, prepared }) => mode == run && prepared,
            (Kind::VariableRun, Twin::UseRequestPageSet) => true,
            (Kind::StaticAndVariableRun, Twin::Static(m, IdFalse)) => m == run,
            (Kind::StaticAndVariableRun, Twin::Variable { mode, prepared }) => mode == run && prepared,
            (Kind::StaticAndVariableRun, Twin::UseRequestPageSet) => true,
            (Kind::PoEarlier | Kind::RdlcEarlier | Kind::VariableRun | Kind::StaticAndVariableRun, Twin::FirstUse) => {
                true
            }
            (Kind::StaticSaveXml, Twin::SaveStaticXml | Twin::SaveStaticXmlRef | Twin::SaveStaticXmlRefDropped) => true,
            (Kind::RdlcEarlier, t) => rdlc_earlier(t, letter == Letter::X, init_quits),
            _ => false,
        }
    }
}

/// The forms of the Main cells: every letter for the Run family, the argument forms of Execute, the Xml and Pdf SaveAs and the steps of the
/// variable chains; X alone for the rest (:2785-3158, :4183-4253).
fn rdlc_earlier(twin: Twin, x: bool, init_quits: bool) -> bool {
    match twin {
        Twin::Static(..)
        | Twin::Variable { .. }
        | Twin::FirstUse
        | Twin::SetTableView
        | Twin::UseRequestPageSet
        | Twin::ExecuteParams
        | Twin::ExecuteRef
        | Twin::ExecuteParamsRef
        | Twin::SaveStaticXml
        | Twin::SaveXmlOrPdf => true,
        // Execute without parameters: every letter for a report whose OnInitReport quits (FIQ, :7349), X alone otherwise (:2785).
        Twin::Execute => x || init_quits,
        Twin::SaveStaticXmlRef
        | Twin::ExecuteVariable
        | Twin::SaveOther
        | Twin::SaveWithArgs
        | Twin::RunRequestPage
        | Twin::ObjectId
        | Twin::UseRequestPage
        | Twin::WordXmlPart
        | Twin::Layout
        | Twin::DefaultLayout
        | Twin::LanguageOrRegion => x,
        Twin::SaveStaticXmlRefDropped => false,
    }
}
