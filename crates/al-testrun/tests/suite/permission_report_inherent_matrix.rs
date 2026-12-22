//! The gate of an unlowered session as a table (assumption `report-inherent-permissions-execute`, corpus PR 2136,
//! `corpus-pr2136:"LT RIT Twin Tests"`, tests/al-language/permissions/report-substitute/ReportInherentTwins.al at 7dd3814e1d): one
//! representative report per kind of `report_features::Starts` and one test per start form and letter (X = InherentPermissions,
//! E = InherentEntitlements, B = both), and the twin N of each report without the property. A start form is served for a kind only where
//! `SERVED` lists it, with the cell that ran that form on a report of that kind; every other form of that kind is refused with main's
//! text. A served form ends as its twin ends. A widening of the gate has to change this table.

use super::permission_report_inherent_x::run_app;
use super::permission_writes::{BASE, run_main_on};
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};

/// A report kind: the report body with `{L}` where the property lines go, and whether it has a request page (K2).
struct Kind {
    key: &'static str,
    page: bool,
    body: &'static str,
}

const ITEM: &str = r#"dataset { dataitem(Row; "MX Row") { column(Id; Id) { } } }"#;
const LOG: &str =
    r#"trigger OnPreReport() var Log: Record "MX Log"; begin Log.Name := 'a'; if Log.Insert() then; end;"#;
const RDLC: &str = "rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }";

/// Earlier RDLC (a subset of "LT RIT Main"), the same with an OnInitReport that quits (refused), Earlier ProcessingOnly with an item and a
/// request page (like "LT RIT PO"), without an item (the Pin cells), then the kinds of round 6 and 7: StaticRun (P cells), VariableRun
/// (P2), StaticAndVariableRun (C1), StaticSaveXml (R1 to R4, C2, S1), an RDLC report with a request page that is not shown (FRP).
fn kinds() -> Vec<Kind> {
    let rdlc = format!("UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} ");
    let pair = format!("UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} {ITEM} ");
    vec![
        Kind {
            key: "K1",
            page: false,
            body: leak(format!("{rdlc}{LOG}")),
        },
        // G3_12b's item itself: the virtual Integer table with `where(Number = filter(1 .. 3))` (:2333-:2483). Its dropped forms are served.
        Kind {
            key: "K1i",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} dataset {{ dataitem(Row; Integer) {{ DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); column(Num; Number) {{ }} }} }} {RDLC} {LOG}"
            )),
        },
        Kind {
            key: "K1q",
            page: false,
            body: leak(format!(
                "{rdlc}trigger OnInitReport() begin CurrReport.Quit(); end; {LOG}"
            )),
        },
        Kind {
            key: "K2",
            page: true,
            body: leak(format!(
                "ProcessingOnly = true; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ }} }} requestpage {{ layout {{ area(Content) {{ field(ReqText; ReqText) {{ ApplicationArea = All; }} }} }} }} var ReqText: Text; {LOG}"
            )),
        },
        Kind {
            key: "K3",
            page: false,
            body: leak(format!("ProcessingOnly = true; UseRequestPage = false; {{L}} {LOG}")),
        },
        Kind {
            key: "K4",
            page: false,
            body: "ProcessingOnly = true; UseRequestPage = false; {L} dataset { dataitem(Row; \"MX Row\") { } } trigger OnPreReport() begin Prep(); end; local procedure Prep() var Log: Record \"MX Log\"; begin Log.Name := 'a'; if Log.Insert() then; end;",
        },
        Kind {
            key: "K5",
            page: false,
            body: "ProcessingOnly = true; {L} trigger OnPreReport() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; var Gl: Text[30];",
        },
        // The first use of K5 by a procedure with an attribute, or with a bounded Text parameter (it can raise a length error): no cell.
        Kind {
            key: "K5a",
            page: false,
            body: "ProcessingOnly = true; {L} trigger OnPreReport() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; [TryFunction] procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; var Gl: Text[30];",
        },
        Kind {
            key: "K5b",
            page: false,
            body: "ProcessingOnly = true; {L} trigger OnPreReport() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; procedure SetGlobal(NewValue: Text[3]) begin Gl := NewValue; end; var Gl: Text[30];",
        },
        Kind {
            key: "K6",
            page: false,
            body: "ProcessingOnly = true; UseRequestPage = false; {L} trigger OnPreReport() begin Prep(); end; procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; local procedure Prep() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; var Gl: Text[30];",
        },
        Kind {
            key: "K7",
            page: false,
            body: leak(format!("{pair}{LOG}")),
        },
        // No trigger at all: the report of S1.
        Kind {
            key: "K7s",
            page: false,
            body: leak(pair.clone()),
        },
        // The same with RequestFilterFields: not S1's report (C2 has them), so a dropped result stays refused.
        Kind {
            key: "K7c",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { RequestFilterFields = Id; column(Id; Id) { } } }",
        },
        // The report of S1 with a column over a variable instead of a field: not S1's report, so a dropped result stays refused.
        Kind {
            key: "K7v",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } column(Gl; Gl) { } } } var Gl: Text;",
        },
        // OnPreReport raises an error: the dropped call raises it, the used call answers false (R9 fail cells :13584, :13614).
        Kind {
            key: "K7f",
            page: false,
            body: leak(format!("{pair}trigger OnPreReport() begin Error('boom'); end;")),
        },
        // The shape of cell R8 (:13644-:13734): a non-temporary item with RequestFilterFields, then a temporary item over
        // another table; started with a RecordRef of the first item's table (no cell ran it without one).
        Kind {
            key: "K7t",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { RequestFilterFields = Id; column(Id; Id) { } } dataitem(Tmp; \"MX Log\") { UseTemporary = true; column(TmpName; Name) { } } }",
        },
        // The same with the temporary item over the first item's own table: R8's items are over two tables, no cell ran one table.
        Kind {
            key: "K7u",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { RequestFilterFields = Id; column(Id; Id) { } } dataitem(Tmp; \"MX Row\") { UseTemporary = true; column(TmpId; Id) { } } }",
        },
        // Item structures of corpus PR 2136 round 10 (Twin10 G1_S1 to G1_S10, `rdlc_items_measured`): K9a two top-level items over one table
        // (S1 and S2, SaveAs with the result used only); K9b three siblings over two tables, K9c a chain of three linked items that state no
        // `DataItemLinkReference` (every cell states it) and K9e linked items over a table the parent does not read refuse; K9d is the chain
        // of S4. The structure is decided by each item (top level or nested, linked, temporary), not by a count.
        Kind {
            key: "K9a",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } } dataitem(Row2; \"MX Row\") { column(Id2; Id) { } } }",
        },
        Kind {
            key: "K9b",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } } dataitem(Log1; \"MX Log\") { column(N1; Name) { } } dataitem(Row3; \"MX Row\") { column(Id3; Id) { } } }",
        },
        Kind {
            key: "K9c",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } dataitem(Inner; \"MX Row\") { DataItemLink = Id = field(Id); column(InId; Id) { } dataitem(Inner2; \"MX Row\") { DataItemLink = Id = field(Id); column(In2Id; Id) { } } } } }",
        },
        Kind {
            key: "K9d",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } dataitem(Inner; \"MX Row\") { DataItemLinkReference = Row; DataItemLink = Id = field(Id); column(InId; Id) { } dataitem(Inner2; \"MX Row\") { DataItemLinkReference = Inner; DataItemLink = Id = field(Id); column(In2Id; Id) { } } } } }",
        },
        Kind {
            key: "K9e",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } dataitem(Inner; \"MX Log\") { DataItemLinkReference = Row; DataItemLink = Name = field(Id); column(InName; Name) { } } } }",
        },
        // Facts only the cells of the Twin10 cells (corpus PR 2136 round 10) ran, with the result used: a nested temporary item over the parent's
        // own table (G5_20 :2753), `order(descending)` (G5_19 :2693), a `filter(` on a Text field (G5_19). Their dropped results have no cell.
        Kind {
            key: "K9f",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ column(Id; Id) {{ }} dataitem(Tmp; \"MX Row\") {{ UseTemporary = true; column(TmpId; Id) {{ }} }} }} }} {LOG}"
            )),
        },
        Kind {
            key: "K9g",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ DataItemTableView = sorting(Id) order(descending); column(Id; Id) {{ }} }} }} {LOG}"
            )),
        },
        Kind {
            key: "K9h",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Log\") {{ DataItemTableView = sorting(Name) where(Name = filter('a'|'b')); column(N; Name) {{ }} }} }} {LOG}"
            )),
        },
        // The same two views with a blank before the parenthesis: the same fact, so the same forms.
        Kind {
            key: "K9i",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ DataItemTableView = sorting(Id) order (descending); column(Id; Id) {{ }} }} }} {LOG}"
            )),
        },
        Kind {
            key: "K9j",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Log\") {{ DataItemTableView = sorting(Name) where(Name = filter ('a'|'b')); column(N; Name) {{ }} }} }} {LOG}"
            )),
        },
        // The view of K9g on a report with a rendering section: only SaveAs cells ran it, so `Run(Id, false)` keeps main's refusal.
        Kind {
            key: "K9k",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ DataItemTableView = sorting(Id) order(descending); column(Id; Id) {{ }} }} }} {RDLC} {LOG}"
            )),
        },
        // A property stated with its default: `UseTemporary = false` makes no temporary item (a nested item without a link refuses),
        // `IncludeCaption = false` no caption column (R3 states `true`).
        Kind {
            key: "K9l",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { } dataitem(Tmp; \"MX Row\") { UseTemporary = false; column(TmpId; Id) { } } } }",
        },
        Kind {
            key: "K9m",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Row; \"MX Row\") { column(Id; Id) { IncludeCaption = false; } } }",
        },
        // `UseTemporary` over a table with `TableType = Temporary`: the record is temporary whatever the property says, no cell has one.
        Kind {
            key: "K9n",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ column(Id; Id) {{ }} dataitem(Tmp; \"MX Tmp\") {{ UseTemporary = false; column(TmpId; Id) {{ }} }} }} }} {LOG}"
            )),
        },
        Kind {
            key: "K9o",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ column(Id; Id) {{ }} dataitem(Tmp; \"MX Tmp\") {{ UseTemporary = true; column(TmpId; Id) {{ }} }} }} }} {LOG}"
            )),
        },
        // A view condition on a type no cell has: `const(..)` on a Text field, `filter(..)` on a Date field.
        Kind {
            key: "K9p",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Log\") {{ DataItemTableView = sorting(Name) where(Name = const('a')); column(N; Name) {{ }} }} }} {LOG}"
            )),
        },
        Kind {
            key: "K9q",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ DataItemTableView = sorting(Id) where(Day = filter(<> 0D)); column(Id; Id) {{ }} }} }} {LOG}"
            )),
        },
        // A reportextension of the report of K1: its own OnPreReport and a plain added column (FRX :6569-, G2_11d :4010-:4070)...
        Kind {
            key: "K10",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ dataset {{ add(Row) {{ column(IdAgain; Id) {{ }} }} }} trigger OnPreReport() var Log: Record \"MX Log\"; begin Log.Name := 'e'; if Log.Insert() then; end;"
            )),
        },
        // ... and what no cell's extension has: a data item, a column property, a `modify`, labels, a request page, a layout.
        Kind {
            key: "K10a",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ dataset {{ addlast(Row) {{ dataitem(Extra; \"MX Row\") {{ DataItemTableView = sorting(Id) order(descending); column(ExtraId; Id) {{ }} }} }} }}"
            )),
        },
        Kind {
            key: "K10b",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ dataset {{ add(Row) {{ column(IdAgain; Id) {{ IncludeCaption = false; }} }} }}"
            )),
        },
        Kind {
            key: "K10c",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ dataset {{ modify(Row) {{ RequestFilterFields = Id; }} }}"
            )),
        },
        Kind {
            key: "K10d",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ labels {{ Lbl = 'x'; }}"
            )),
        },
        Kind {
            key: "K10e",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ requestpage {{ layout {{ area(Content) {{ field(ExtF; ExtF) {{ ApplicationArea = All; }} }} }} }} var ExtF: Text;"
            )),
        },
        Kind {
            key: "K10g",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ requestpage {{ layout {{ area(Content) {{ field(ExtF; ExtF) {{ ApplicationArea = All; }} }} }} }} trigger OnPreReport() begin ExtF := 'e'; end; var ExtF: Text;"
            )),
        },
        Kind {
            key: "K10f",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} {LOG} }} reportextension {{XID}} \"{{NAME}} Ext\" extends \"{{NAME}}\" {{ rendering {{ layout(M) {{ Type = RDLC; LayoutFile = './src/Rx.rdlc'; }} }}"
            )),
        },
        // The same items in the other order (the temporary one first): no cell ran it.
        Kind {
            key: "K7r",
            page: false,
            body: "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {L} dataset { dataitem(Tmp; \"MX Log\") { UseTemporary = true; column(TmpName; Name) { } } dataitem(Row; \"MX Row\") { RequestFilterFields = Id; column(Id; Id) { } } }",
        },
        Kind {
            key: "K8",
            page: false,
            body: leak(format!(
                "DefaultRenderingLayout = L; {{L}} {ITEM} requestpage {{ layout {{ area(Content) {{ field(ReqA; ReqA) {{ ApplicationArea = All; }} field(ReqB; ReqB) {{ ApplicationArea = All; }} }} }} trigger OnOpenPage() begin ReqA := 'a'; end; }} {RDLC} var ReqA: Text; ReqB: Text; {LOG}"
            )),
        },
    ]
}

fn leak(s: String) -> &'static str {
    Box::leak(s.into_boxed_str())
}

/// A start form: the statements after `{R}` is `Report::"<name>"` and `V` a variable of the report. `page`: the form opens the request
/// page of K2 (its test needs the handler).
struct Form {
    name: &'static str,
    page: bool,
    body: &'static str,
}

#[rustfmt::skip]
const FORMS: &[Form] = &[
    Form { name: "RunId", page: true, body: "Report.Run({R});" },
    Form { name: "RunModalId", page: true, body: "Report.RunModal({R});" },
    Form { name: "RunIdFalse", page: false, body: "Report.Run({R}, false);" },
    Form { name: "RunModalIdFalse", page: false, body: "Report.RunModal({R}, false);" },
    Form { name: "RunIdFalseFalse", page: false, body: "Report.Run({R}, false, false);" },
    Form { name: "RunIdFalseFalseRec", page: false, body: "Report.Run({R}, false, false, Row);" },
    Form { name: "RunIdTrue", page: true, body: "Report.Run({R}, true);" },
    Form { name: "RunSystemPrinter", page: false, body: "Report.Run({R}, false, true);" },
    Form { name: "VarRun", page: true, body: "V.Run();" },
    Form { name: "VarRunModal", page: true, body: "V.RunModal();" },
    Form { name: "VarUrpFalseRun", page: false, body: "V.UseRequestPage(false); V.Run();" },
    Form { name: "VarSetViewUrpFalseRun", page: false, body: "V.SetTableView(Row); V.UseRequestPage(false); V.Run();" },
    Form { name: "VarProcThenRun", page: false, body: "V.SetGlobal('a'); V.UseRequestPage(false); V.Run();" },
    Form { name: "VarProcThenRunTwice", page: false, body: "V.SetGlobal('a'); V.UseRequestPage(false); V.Run(); V.SetGlobal('b'); V.UseRequestPage(false); V.Run();" },
    Form { name: "VarProcThenRunModal", page: false, body: "V.SetGlobal('a'); V.UseRequestPage(false); V.RunModal();" },
    Form { name: "VarProcThenRunNoUrp", page: false, body: "V.SetGlobal('a'); V.Run();" },
    Form { name: "VarProcUrpProcRun", page: false, body: "V.SetGlobal('a'); V.UseRequestPage(false); V.SetGlobal('b'); V.Run();" },
    Form { name: "ExecEmpty", page: false, body: "Report.Execute({R}, '');" },
    Form { name: "ExecParams", page: false, body: "Report.Execute({R}, Params);" },
    Form { name: "ExecRef", page: false, body: "Ref.GetTable(Row); Report.Execute({R}, '', Ref);" },
    Form { name: "ExecParamsRef", page: false, body: "Ref.GetTable(Row); Report.Execute({R}, Params, Ref);" },
    Form { name: "ExecVarEmpty", page: false, body: "V.Execute('');" },
    Form { name: "ExecVarParams", page: false, body: "V.Execute(Params);" },
    Form { name: "SaveXmlStatic", page: false, body: "Res := Report.SaveAs({R}, '', ReportFormat::Xml, OutS);" },
    Form { name: "SaveXmlRef", page: false, body: "Ref.GetTable(Row); Res := Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);" },
    Form { name: "SaveXmlRefDropped", page: false, body: "Ref.GetTable(Row); Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);" },
    // A RecordRef of a table no data item reads: the cells' RecordRef is the item's table.
    Form { name: "SaveXmlRefOtherTable", page: false, body: "Ref.Open(53001); Res := Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);" },
    Form { name: "SaveXmlRefDroppedOtherTable", page: false, body: "Ref.Open(53001); Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);" },
    Form { name: "SaveXmlDropped", page: false, body: "Report.SaveAs({R}, '', ReportFormat::Xml, OutS);" },
    Form { name: "SavePdfStatic", page: false, body: "Res := Report.SaveAs({R}, '', ReportFormat::Pdf, OutS);" },
    Form { name: "SavePdfParams", page: false, body: "Res := Report.SaveAs({R}, Params, ReportFormat::Pdf, OutS);" },
    Form { name: "SaveHtmlStatic", page: false, body: "Res := Report.SaveAs({R}, '', ReportFormat::Html, OutS);" },
    Form { name: "SaveWordStatic", page: false, body: "Res := Report.SaveAs({R}, '', ReportFormat::Word, OutS);" },
    Form { name: "SaveExcelStatic", page: false, body: "Res := Report.SaveAs({R}, '', ReportFormat::Excel, OutS);" },
    Form { name: "SaveXmlVar", page: false, body: "Res := V.SaveAs('', ReportFormat::Xml, OutS);" },
    Form { name: "SavePdfVar", page: false, body: "Res := V.SaveAs('', ReportFormat::Pdf, OutS);" },
    Form { name: "SaveHtmlVar", page: false, body: "Res := V.SaveAs('', ReportFormat::Html, OutS);" },
    Form { name: "SaveWordVar", page: false, body: "Res := V.SaveAs('', ReportFormat::Word, OutS);" },
    Form { name: "SaveExcelVar", page: false, body: "Res := V.SaveAs('', ReportFormat::Excel, OutS);" },
    Form { name: "RunRequestPageStatic", page: true, body: "Ans := Report.RunRequestPage({R});" },
    Form { name: "RunRequestPageParams", page: true, body: "Ans := Report.RunRequestPage({R}, Params);" },
    Form { name: "RunRequestPageVar", page: true, body: "Ans := V.RunRequestPage();" },
    Form { name: "PrintStatic", page: false, body: "Report.Print({R}, '');" },
    Form { name: "PrintVar", page: false, body: "V.Print('');" },
    Form { name: "SetTableViewVar", page: false, body: "V.SetTableView(Row);" },
    Form { name: "ObjectIdVar", page: false, body: "Ans := V.ObjectId(false);" },
    Form { name: "UrpGetter", page: false, body: "Bl := V.UseRequestPage();" },
    Form { name: "UrpSetter", page: false, body: "V.UseRequestPage(false);" },
    // The one served step is UseRequestPage(false) after a procedure of the report; `true` and a step with no procedure before reach `report_schema`, which refuses.
    Form { name: "UrpTrue", page: false, body: "V.UseRequestPage(true);" },
    Form { name: "VarProcThenUrpTrueRun", page: false, body: "V.SetGlobal('a'); V.UseRequestPage(true); V.Run();" },
    Form { name: "WordXmlPartStatic", page: false, body: "Ans := Report.WordXmlPart({R});" },
    Form { name: "WordXmlPartVar", page: false, body: "Ans := V.WordXmlPart();" },
    Form { name: "RdlcLayoutVar", page: false, body: "V.RdlcLayout(InS);" },
    Form { name: "WordLayoutVar", page: false, body: "V.WordLayout(InS);" },
    Form { name: "ExcelLayoutVar", page: false, body: "V.ExcelLayout(InS);" },
    Form { name: "DefaultLayoutVar", page: false, body: "Ans := Format(V.DefaultLayout());" },
    Form { name: "LanguageVar", page: false, body: "V.Language(1031); Ans := Format(V.Language());" },
    Form { name: "FormatRegionVar", page: false, body: "V.FormatRegion('de-DE'); Ans := V.FormatRegion();" },
    // Every builtin on a variable of a declaring report (the builtins the runner does not implement refuse in the dispatch, before the report).
    Form { name: "VarBreak", page: false, body: "V.Break();" },
    Form { name: "VarSkip", page: false, body: "V.Skip();" },
    Form { name: "VarQuit", page: false, body: "V.Quit();" },
    Form { name: "VarPageNo", page: false, body: "Ans := Format(V.PageNo());" },
    Form { name: "VarNewPage", page: false, body: "V.NewPage();" },
    Form { name: "VarShowOutput", page: false, body: "Bl := V.ShowOutput();" },
    Form { name: "VarCreateTotals", page: false, body: "V.CreateTotals(Row.Id);" },
    Form { name: "VarTotalsCausedBy", page: false, body: "Ans := Format(V.TotalsCausedBy());" },
    Form { name: "VarPrintOnlyIfDetail", page: false, body: "Bl := V.PrintOnlyIfDetail();" },
    Form { name: "VarIsReadOnly", page: false, body: "Bl := V.IsReadOnly();" },
    Form { name: "VarPreview", page: false, body: "Bl := V.Preview();" },
    Form { name: "VarPaperSource", page: false, body: "Ans := Format(V.PaperSource(1));" },
    Form { name: "VarSaveAsPdfFile", page: false, body: "V.SaveAsPdf('a.pdf');" },
    Form { name: "StaticSaveAsPdfFile", page: false, body: "Report.SaveAsPdf({R}, 'a.pdf');" },
    Form { name: "VarSaveAsExcelFile", page: false, body: "V.SaveAsExcel('a.xlsx');" },
    Form { name: "VarSaveAsWordFile", page: false, body: "V.SaveAsWord('a.docx');" },
    Form { name: "VarSaveAsHtmlFile", page: false, body: "V.SaveAsHtml('a.html');" },
];

/// The forms only the kinds with a public procedure have.
const PROCEDURE_FORMS: &[&str] = &[
    "VarProcThenRun",
    "VarProcThenRunTwice",
    "VarProcThenRunModal",
    "VarProcThenRunNoUrp",
    "VarProcUrpProcRun",
    "VarProcThenUrpTrueRun",
];

/// One served row: the kind, the start form, and the cells that ran it (ReportInherentTwins.al at 7dd3814e1d, the lines of the X, E and
/// B tests). Every row holds for X, E and B. Every (kind, form) not listed is refused.
#[rustfmt::skip]
const SERVED: &[(&str, &str, &str)] = &[
    // Earlier RDLC with an item (Main and the feature cells of rounds 1 to 5).
    ("K1", "RunIdFalse", ":3953/:3963/:3973"),
    ("K1", "SaveXmlStatic", ":2805/:2815/:2825"),
    // Earlier ProcessingOnly with an item and a request page that is not shown (PO cells).
    ("K2", "RunIdFalse", ":4878/:4888/:4898"),
    // Earlier ProcessingOnly without an item (Pin cells).
    ("K3", "RunIdFalse", ":5088/:5098/:5108"),
    // StaticRun (P1, P3, P4, P5).
    ("K4", "RunIdFalse", "P1 :10771/:10781/:10791, P3 :10832-:10887, P4 :10963-:10983, P5 :10993-:11013"),
    // VariableRun (P2): the procedure first, then UseRequestPage(false) and Run, once.
    ("K5", "VarProcThenRun", "P2 :10801/:10811/:10821"),
    // StaticAndVariableRun (C1).
    ("K6", "RunIdFalse", "C1_RunIdFalse :12359/:12370/:12381"),
    ("K6", "VarProcThenRun", "C1_Var_ConfirmYes :12392/:12403/:12414, C1_Var_ConfirmNo :12425/:12436/:12447"),
    // StaticSaveXml (R1 to R4, C2).
    ("K7", "SaveXmlStatic", "R1-R4 NoRef :10321-:10761, C2 :12457/:12467/:12477, R9 :13901"),
    ("K7", "SaveXmlRef", "R1-R4 :10291-:10751, C2 :12487/:12497/:12507"),
    // A report without a trigger: S1's, and one with RequestFilterFields (C2).
    ("K7s", "SaveXmlStatic", "C2 :12457/:12467/:12477"),
    ("K7s", "SaveXmlRef", "C2 :12487/:12497/:12507, S1_Plain_ResultUsed :12607/:12617/:12627"),
    ("K7c", "SaveXmlStatic", "C2 :12457/:12467/:12477"),
    ("K7c", "SaveXmlRef", "C2 :12487/:12497/:12507"),
    ("K7v", "SaveXmlStatic", "C2 :12457/:12467/:12477"),
    ("K7v", "SaveXmlRef", "C2 :12487/:12497/:12507"),
    // The dropped result with a RecordRef, for the reports of the used cells: S1 (:12577), C2 (:13344-:13434), a report with OnPreReport
    // (R9 :13524) and R8 (:13644).
    ("K7", "SaveXmlRefDropped", "R9 :13524/:13534/:13544"),
    ("K7s", "SaveXmlRefDropped", "S1_Plain_ResultDropped :12577/:12587/:12597, C2 :13344"),
    ("K7c", "SaveXmlRefDropped", "C2 :13344-:13434"),
    ("K7v", "SaveXmlRefDropped", "C2 :13344-:13434"),
    // OnPreReport raises: the used call answers false with an empty stream, the dropped call raises (R9 :13584, :13614, R8 :13704, :13734).
    // Without a RecordRef (the empty Variant of the helper), a report with an OnPreReport: R9 dropped :13871 and used :13901; an error
    // in OnPreReport: dropped :13931 (raises), used :13961 (false, nothing written).
    ("K7", "SaveXmlDropped", "R9 :13871"),
    ("K7f", "SaveXmlStatic", "R9 :13961"),
    ("K7f", "SaveXmlDropped", "R9 :13931"),
    ("K7f", "SaveXmlRef", "R9 :13614, R8 :13734"),
    ("K7f", "SaveXmlRefDropped", "R9 :13584, R8 :13704"),
    // A top-level temporary item, the RecordRef forms only.
    ("K7t", "SaveXmlRef", "R8 :13674"),
    ("K7t", "SaveXmlRefDropped", "R8 :13644"),
    // Round 10: a rendering section with an OnPreReport and the result dropped, no request page (G3_12b ok :2333, :2393, error :2423, :2483).
    ("K1", "SaveXmlDropped", "G3_12b_ok_NoRef_Dropped :2333/G3_12b_err_NoRef_Dropped :2423"),
    ("K1", "SaveXmlRefDropped", "G3_12b_ok_RecordRef_Dropped :2393/G3_12b_err_RecordRef_Dropped :2483"),
    ("K1i", "SaveXmlDropped", "G3_12b_ok_NoRef_Dropped :2333/G3_12b_err_NoRef_Dropped :2423"),
    // The forms K1 serves with the same kind (`Earlier`); the Ref form of the matrix reads "MX Row", not the Integer table (a RecordRef of
    // another table keeps main's refusal).
    ("K1i", "RunIdFalse", ":3953/:3963/:3973 (as K1)"),
    ("K1i", "SaveXmlStatic", "G3_12b_ok_NoRef_Used :2363, :2805/:2815/:2825 (as K1)"),
    // Two top-level items over one table, the result used (G1_S1_LP_SA :1223, _SAR :1253, G1_S2_LP_SA :1373, _SAR :1403).
    ("K9a", "SaveXmlStatic", "G1_S1_LP_SA :1223, G1_S2_LP_SA :1373"),
    ("K9a", "SaveXmlRef", "G1_S1_LP_SAR :1253, G1_S2_LP_SAR :1403"),
    // A chain of linked items that state their parent (G1_S4_LP_SA :1643, _SAR :1673).
    ("K9d", "SaveXmlStatic", "G1_S4_LP_SA :1643"),
    ("K9d", "SaveXmlRef", "G1_S4_LP_SAR :1673"),
    // Round 10 facts, the result used only (G5_20 :2753, :2783; G5_19 :2693).
    ("K9f", "SaveXmlStatic", "G5_20_LP_SA :2753"),
    ("K9f", "SaveXmlRef", "G5_20_LP_SAR :2783"),
    ("K9g", "SaveXmlStatic", "G5_19 :2693"),
    ("K9g", "SaveXmlRef", "G5_19 :2693"),
    ("K9h", "SaveXmlStatic", "G5_19 :2693"),
    // The RecordRef of "MX Log" is of the item's table.
    ("K9h", "SaveXmlRefOtherTable", "G5_19 :2693"),
    ("K9i", "SaveXmlStatic", "G5_19 :2693"),
    ("K9i", "SaveXmlRef", "G5_19 :2693"),
    ("K9j", "SaveXmlStatic", "G5_19 :2693"),
    ("K9j", "SaveXmlRefOtherTable", "G5_19 :2693"),
    ("K9k", "SaveXmlStatic", "G5_19 :2693"),
    // The report of K1 with a reportextension (FRX in rounds 1 to 5, G2_11d :4010-:4070 of Twin10), the forms of K1.
    ("K10", "RunIdFalse", "FRX, as K1"),
    ("K10", "SaveXmlStatic", "FRX, as K1"),
    ("K10", "SaveXmlDropped", "G3_12b, as K1"),
    ("K10", "SaveXmlRefDropped", "G3_12b, as K1"),
    // An RDLC report with a request page that is not shown (FRP).
    ("K8", "RunIdFalse", "FRP :7171/:7181/:7191"),
    ("K8", "SaveXmlStatic", "FRP :7201/:7211/:7221"),
];

/// The twin N and the letters of every kind.
const LETTERS: [(char, &str); 4] = [
    ('X', "InherentPermissions = X;"),
    ('E', "InherentEntitlements = X;"),
    ('B', "InherentPermissions = X; InherentEntitlements = X;"),
    ('N', ""),
];

fn params(name: &str, id: u32) -> String {
    format!(
        r#"<?xml version="1.0" standalone="yes"?><ReportParameters name="{name}" id="{id}"><Options /><DataItems /></ReportParameters>"#
    )
}

fn forms_of(kind: &Kind) -> impl Iterator<Item = &'static Form> + '_ {
    FORMS
        .iter()
        .filter(|f| !PROCEDURE_FORMS.contains(&f.name) || matches!(kind.key, "K5" | "K5a" | "K5b" | "K6"))
}

/// The app: two tables, one report per kind and letter, one test codeunit per kind and letter with one test per form. Every test
/// codeunit has `TestPermissions = Disabled`, as the cells' codeunits.
fn app() -> String {
    let mut out = vec![
        r#"table 53000 "MX Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } field(3; Day; Date) { } } keys { key(PK; Id) { Clustered = true; } } }"#.to_string(),
        r#"table 53001 "MX Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }"#.to_string(),
        r#"table 53002 "MX Tmp" { TableType = Temporary; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }"#.to_string(),
    ];
    let (mut rid, mut cid) = (53100u32, 53500u32);
    for k in kinds() {
        for (letter, property) in LETTERS {
            let name = format!("MX {} {letter}", k.key);
            out.push(format!(
                "report {rid} \"{name}\" {{ {} }}",
                k.body
                    .replace("{L}", property)
                    .replace("{NAME}", &name)
                    .replace("{XID}", &(rid + 1000).to_string())
            ));
            let mut tests = String::new();
            for f in forms_of(&k) {
                let attrs = if k.page && f.page {
                    "[Test] [HandlerFunctions('PageH')]"
                } else {
                    "[Test]"
                };
                tests.push_str(&format!(
                    "{attrs} procedure {key}_{letter}_{form}() var V: Report \"{name}\"; Row: Record \"MX Row\"; Ref: RecordRef; OutS: OutStream; InS: InStream; Res: Boolean; Bl: Boolean; Ans: Text; Params: Text; begin Row.Id := 1; if Row.Insert() then; Commit(); Row.Data.CreateOutStream(OutS); Params := '{xml}'; Row.SetRange(Id, 1); {body} end; ",
                    key = k.key,
                    form = f.name,
                    xml = params(&name, rid),
                    body = f.body.replace("{R}", &format!("Report::\"{name}\"")),
                ));
            }
            let handler = if k.page {
                format!(
                    "[RequestPageHandler] procedure PageH(var R: TestRequestPage \"{name}\") begin R.OK().Invoke(); end;"
                )
            } else {
                String::new()
            };
            out.push(format!(
                "codeunit {cid} \"MX T {} {letter}\" {{ Subtype = Test; TestPermissions = Disabled; {tests}{handler} }}",
                k.key
            ));
            rid += 1;
            cid += 1;
        }
    }
    out.join("\n")
}

fn result<'a>(rt: &'a CorpusRuntime, test: &str) -> &'a al_testrun::runtime::TestResult {
    rt.results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
}

fn main_text(why: &str) -> bool {
    why.contains("report property") && why.contains("is not supported yet")
}

/// The gate served the form for this kind and letter: the start passed it and recorded the assumption. A refused form is not run and
/// ends with main's text for the report's property (the start gates' own reasons, for a subscriber or a report on the stack, have their
/// own test below); an earlier step of it (a `UseRequestPage(false)` before the refused `Run`) may have
/// recorded the assumption.
/// `Err` when the outcome is neither a refusal with main's text nor a run under the assumption.
fn served(rt: &CorpusRuntime, test: &str) -> Result<bool, String> {
    let r = result(rt, test);
    if matches!(&r.outcome, Outcome::NotRun(why) if main_text(why)) {
        return Ok(false);
    }
    if r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute) {
        return Ok(true);
    }
    Err(format!(
        "{test}: neither main's text nor the assumption: {:?}",
        r.outcome
    ))
}

/// The outcome without what names the report: its name and ids.
fn shape(outcome: &Outcome, name: &str) -> String {
    let text = format!("{outcome:?}").replace(name, "REPORT");
    // The harness appends the earlier refused tests to a failure; they are no part of the outcome.
    let text = text
        .split("\\nran after refused test")
        .next()
        .unwrap_or_default()
        .to_string();
    let mut out = String::new();
    for c in text.chars() {
        if !c.is_ascii_digit() || !out.ends_with('#') {
            out.push(if c.is_ascii_digit() { '#' } else { c });
        }
    }
    out
}

#[test]
fn every_start_form_is_served_for_the_kinds_of_its_cells_and_refused_otherwise() {
    // The base app also holds the virtual table `Integer` (G3_12b's item), which a report of K1i reads.
    let base = format!(
        "{BASE}\ntable 2000000026 Integer {{ fields {{ field(1; Number; Integer) {{ }} }} keys {{ key(PK; Number) {{ Clustered = true; }} }} }}"
    );
    let rt = run_main_on(&app(), &base, &RunOptions::default());
    let mut wrong = Vec::new();
    for k in kinds() {
        for f in forms_of(&k) {
            let expected = SERVED.iter().any(|(key, form, _)| *key == k.key && *form == f.name);
            for (letter, _) in LETTERS.iter().take(3) {
                let test = format!("{}_{letter}_{}", k.key, f.name);
                let got = match served(&rt, &test) {
                    Ok(got) => got,
                    Err(e) => {
                        wrong.push(e);
                        continue;
                    }
                };
                if got != expected {
                    wrong.push(format!(
                        "{test}: {} ({:?})",
                        if expected {
                            "refused, a cell served it"
                        } else {
                            "served, no cell of this kind"
                        },
                        result(&rt, &test).outcome
                    ));
                } else if expected {
                    // A served start ends as its twin without the property ends.
                    let twin = result(&rt, &format!("{}_N_{}", k.key, f.name));
                    let own = result(&rt, &test);
                    let (own_shape, twin_shape) = (
                        shape(&own.outcome, &format!("MX {} {letter}", k.key)),
                        shape(&twin.outcome, &format!("MX {} N", k.key)),
                    );
                    if own_shape != twin_shape {
                        wrong.push(format!("{test}: ends {own_shape}, its twin ends {twin_shape}"));
                    }
                }
            }
        }
    }
    assert!(
        wrong.is_empty(),
        "{} forms differ from the table:\n{}",
        wrong.len(),
        wrong.join("\n")
    );
}

/// The gate refuses a start the cells did not make from test code, whatever the session: with an event subscriber on the call stack and
/// from the code of another report. The refusal names its reason ("with an event subscriber on the call stack", "made by the code of a
/// report"), not main's text; `Direct`, the start from test code, is the control that passes.
#[test]
fn a_start_below_a_subscriber_or_by_the_code_of_a_report_is_refused() {
    let app = r#"
report 53700 "MX Target" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var Log: Record "MX Log"; begin Log.Name := 'a'; if Log.Insert() then; end; }
report 53701 "MX Starter" { ProcessingOnly = true; UseRequestPage = false; trigger OnPreReport() begin Report.Run(Report::"MX Target", false); end; }
report 53705 "MX Proc Target" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var Log: Record "MX Log"; begin Log.Name := 'a'; if Log.Insert() then; end; procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; var Gl: Text; }
codeunit 53706 "MX Var Subscriber" { [EventSubscriber(ObjectType::Codeunit, Codeunit::"MX Publisher", 'OnGo', '', false, false)] local procedure StartVar() var V: Report "MX Proc Target"; begin V.SetGlobal('a'); V.UseRequestPage(false); V.Run(); end; }
codeunit 53702 "MX Publisher" { [IntegrationEvent(false, false)] procedure OnGo() begin end; procedure Go() begin OnGo(); end; }
codeunit 53703 "MX Subscriber" { [EventSubscriber(ObjectType::Codeunit, Codeunit::"MX Publisher", 'OnGo', '', false, false)] local procedure Start() begin Report.Run(Report::"MX Target", false); end; }
table 53001 "MX Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
codeunit 53704 "MX T Context" {
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure Direct() begin Report.Run(Report::"MX Target", false); end;
    [Test] procedure BelowSubscriber() var P: Codeunit "MX Publisher"; begin P.Go(); end;
    [Test] procedure ByAReport() begin Report.Run(Report::"MX Starter", false); end;
}
"#;
    let rt = run_app(app);
    let outcome = |t: &str| result(&rt, t).outcome.clone();
    assert_eq!(outcome("Direct"), Outcome::Pass);
    for (test, by) in [
        ("BelowSubscriber", "with an event subscriber on the call stack"),
        ("ByAReport", "made by the code of a report"),
    ] {
        match outcome(test) {
            Outcome::NotRun(why) => assert!(why.contains(by), "{test}: {why}"),
            other => panic!("{test}: {other:?}"),
        }
    }
}

/// The cells ran in a test codeunit with `TestPermissions = Disabled`: another value, or none, keeps main's refusal.
#[test]
fn a_test_codeunit_without_disabled_test_permissions_keeps_mains_refusal() {
    let app = r#"
report 53800 "MX Target" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var Log: Record "MX Log"; begin Log.Name := 'a'; if Log.Insert() then; end; }
table 53001 "MX Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
codeunit 53801 "MX T Disabled" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run() begin Report.Run(Report::"MX Target", false); end; }
codeunit 53802 "MX T Restrictive" { Subtype = Test; TestPermissions = Restrictive; [Test] procedure Run() begin Report.Run(Report::"MX Target", false); end; }
codeunit 53803 "MX T Default" { Subtype = Test; [Test] procedure Run() begin Report.Run(Report::"MX Target", false); end; }
"#;
    let rt = run_app(app);
    let mut by_codeunit = rt
        .results()
        .iter()
        .map(|r| (r.codeunit_name.clone(), r.outcome.clone()));
    let disabled = by_codeunit.find(|(c, _)| c.contains("Disabled")).expect("ran").1;
    assert_eq!(disabled, Outcome::Pass);
    for r in rt.results().iter().filter(|r| !r.codeunit_name.contains("Disabled")) {
        match &r.outcome {
            Outcome::NotRun(why) => assert!(main_text(why), "{}: {why}", r.codeunit_name),
            other => panic!("{}: {other:?}", r.codeunit),
        }
    }
}

/// R9 states the `DefaultLayout = RDLC; RDLCLayout` pair and an OnPreReport (ReportInherentTwins.al :25727-:25728, :25743): its kind (K7)
/// serves the dropped SaveAs without a RecordRef. A rendering section with an OnPreReport (K1) has the cells G3_12b of round 10
/// (Twin10 :2333, :2423) and serves it too; the same report with a request page (K8, FRP) has none.
#[test]
fn the_dropped_save_without_a_recordref_is_served_where_a_cell_ran_it() {
    let has = |kind: &str| SERVED.iter().any(|r| r.0 == kind && r.1 == "SaveXmlDropped");
    assert!(has("K7"), "R9's report");
    assert!(has("K1"), "G3_12b's rendering section with an OnPreReport");
    assert!(!has("K8"), "a request page: FRP ran no dropped result");
    assert!(!has("K9a"), "G1's structures ran the result used only");
}

/// Cell 28 (Twin10 G5_28_Restrictive_* :3246, :3279, G5_28_NonRestrictive_* :3312, :3345): BC's answer to the attribute differs by host (`read=No`
/// on a local Windows BC 29.0 container, `read=Yes` on the Linux CI container), so the shape is not measurable and a test method with `[TestPermissions(Restrictive)]` or `(NonRestrictive)`
/// in a codeunit with `TestPermissions = Disabled` serves nothing: `SaveAs` and `Run(Id, false)` keep main's refusal, while the
/// Disabled controls (the same forms without the attribute) are served.
#[test]
fn a_method_attribute_serves_nothing() {
    let app = r#"
table 54000 "MA Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
table 54001 "MA Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
report 54010 "MA Pre Post X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var L: Record "MA Log"; begin L.Name := 'a'; if L.Insert() then; end; trigger OnPostReport() begin end; }
report 54013 "MA Pair Pre X" { UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; InherentPermissions = X; dataset { dataitem(Row; "MA Row") { column(Id; Id) { } } } trigger OnPreReport() begin end; }
codeunit 54020 "MA Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Save(Id: Integer) var B: Record "MA Row" temporary; O: OutStream; R: Boolean; begin B.Data.CreateOutStream(O); R := Report.SaveAs(Id, '', ReportFormat::Xml, O); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure Restrictive_PrePost_Run() begin Report.Run(Report::"MA Pre Post X", false); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure NonRestrictive_PrePost_Run() begin Report.Run(Report::"MA Pre Post X", false); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure Restrictive_PairPre_Save() begin Save(Report::"MA Pair Pre X"); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure NonRestrictive_PairPre_Save() begin Save(Report::"MA Pair Pre X"); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure Restrictive_PairPre_Run() begin Report.Run(Report::"MA Pair Pre X", false); end;
    [Test] procedure Disabled_PrePost_Run() begin Report.Run(Report::"MA Pre Post X", false); end;
    [Test] procedure Disabled_PairPre_Save() begin Save(Report::"MA Pair Pre X"); end;
}
"#;
    let rt = run_app(app);
    let served = |t: &str| served(&rt, t).unwrap_or_else(|e| panic!("{e}"));
    for t in ["Disabled_PrePost_Run", "Disabled_PairPre_Save"] {
        assert!(served(t), "{t}: the control cell");
    }
    for t in [
        "Restrictive_PrePost_Run",
        "NonRestrictive_PrePost_Run",
        "Restrictive_PairPre_Save",
        "NonRestrictive_PairPre_Save",
        "Restrictive_PairPre_Run",
    ] {
        assert!(!served(t), "{t}: the attribute serves nothing");
    }
}

/// A RecordRef made from a Variant that holds a record of the item's table (`Ref.GetTable(RecVar)`, the helper of S1_Plain_ResultUsed
/// :12607) is a plain RecordRef of that table: served as the one made from the record itself.
#[test]
fn a_recordref_from_a_variant_of_the_items_table_is_served() {
    let app = r#"
table 54100 "MV Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
report 54110 "MV Pair X" { UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; InherentPermissions = X; dataset { dataitem(Row; "MV Row") { column(Id; Id) { } } } }
codeunit 54120 "MV Saver" { procedure SaveUsed(ReportId: Integer; var Out: OutStream; RecVar: Variant): Boolean var Ref: RecordRef; begin Ref.GetTable(RecVar); exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, Out, Ref)); end; }
codeunit 54121 "MV Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure Variant_Ref() var S: Codeunit "MV Saver"; B: Record "MV Row" temporary; Row: Record "MV Row"; O: OutStream; R: Boolean; begin B.Data.CreateOutStream(O); R := S.SaveUsed(Report::"MV Pair X", O, Row); end;
}
"#;
    let rt = run_app(app);
    assert!(
        served(&rt, "Variant_Ref").expect("outcome"),
        "{:?}",
        result(&rt, "Variant_Ref").outcome
    );
}

/// The RecordRef of the G5_21 cells has every state a fresh `GetTable` gives. One that carries `SetLoadFields`, `ChangeCompany` or
/// `ReadIsolation`, set on the record before `GetTable` or on the RecordRef, is no cell's: the SaveAs with it keeps main's refusal, the
/// plain one is served.
#[test]
fn a_recordref_with_a_state_no_cell_set_is_refused() {
    let app = r#"
table 54200 "MR Row" { fields { field(1; Id; Integer) { } field(2; Val; Integer) { } field(3; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
report 54210 "MR Pair X" { UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; InherentPermissions = X; dataset { dataitem(Row; "MR Row") { column(Id; Id) { } } } }
codeunit 54220 "MR Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Save(var Row: Record "MR Row"; Which: Integer)
    var B: Record "MR Row" temporary; O: OutStream; R: Boolean; Ref: RecordRef;
    begin
        B.Data.CreateOutStream(O);
        Ref.GetTable(Row);
        case Which of
            1: Ref.SetLoadFields(2);
            2: Ref.ChangeCompany(CompanyName());
            3: Ref.ReadIsolation := IsolationLevel::ReadUncommitted;
        end;
        R := Report.SaveAs(Report::"MR Pair X", '', ReportFormat::Xml, O, Ref);
    end;
    [Test] procedure Plain() var Row: Record "MR Row"; begin Save(Row, 0); end;
    [Test] procedure RecSetLoadFields() var Row: Record "MR Row"; begin Row.SetLoadFields(Row.Val); Save(Row, 0); end;
    [Test] procedure RecChangeCompany() var Row: Record "MR Row"; begin Row.ChangeCompany(CompanyName()); Save(Row, 0); end;
    [Test] procedure RecReadIsolation() var Row: Record "MR Row"; begin Row.ReadIsolation := IsolationLevel::ReadUncommitted; Save(Row, 0); end;
    [Test] procedure RefSetLoadFields() var Row: Record "MR Row"; begin Save(Row, 1); end;
    [Test] procedure RefChangeCompany() var Row: Record "MR Row"; begin Save(Row, 2); end;
    [Test] procedure RefReadIsolation() var Row: Record "MR Row"; begin Save(Row, 3); end;
}
"#;
    let rt = run_app(app);
    assert!(
        served(&rt, "Plain").expect("outcome"),
        "{:?}",
        result(&rt, "Plain").outcome
    );
    let served_wrongly: Vec<&str> = [
        "RecSetLoadFields",
        "RecChangeCompany",
        "RecReadIsolation",
        "RefSetLoadFields",
        "RefChangeCompany",
        "RefReadIsolation",
    ]
    .into_iter()
    .filter(|t| served(&rt, t).expect("outcome"))
    .collect();
    assert!(served_wrongly.is_empty(), "{served_wrongly:?}");
}

/// No cell assigned or cleared a permission set while a declaring report ran. The sites where the runner assigns or clears a set
/// (`PermissionTestHelper.AddEffectivePermissionSet`, which "Permissions Mock" calls) refuses while a declaring report is on the stack:
/// from the report's own trigger, from a helper codeunit, from a helper two levels down, and by the DotNet helper called directly. The
/// same report without the assignment is served.
#[test]
fn a_set_changed_while_a_declaring_report_runs_is_refused_at_the_change() {
    let app = r#"
dotnet { assembly("Microsoft.Dynamics.Nav.PermissionTestHelper") {
  type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { } } }
codeunit 54340 "ML Inner" { procedure Lower() var M: Codeunit "Permissions Mock"; begin M.Start(); M.SetExactPermissionSet('ML SET'); end; }
codeunit 54341 "ML Outer" { procedure Lower() var I: Codeunit "ML Inner"; begin I.Lower(); end; }
codeunit 54342 "ML Dot" { procedure Lower() var H: DotNet PermissionTestHelper; begin H := H.PermissionTestHelper(); H.AddEffectivePermissionSet('ML SET'); end; }
report 54310 "ML Plain X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() begin end; }
report 54311 "ML Own X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var M: Codeunit "Permissions Mock"; begin M.Start(); M.SetExactPermissionSet('ML SET'); end; }
report 54312 "ML Helper X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var I: Codeunit "ML Inner"; begin I.Lower(); end; }
report 54313 "ML Deep X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var O: Codeunit "ML Outer"; begin O.Lower(); end; }
report 54314 "ML Dot X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var D: Codeunit "ML Dot"; begin D.Lower(); end; }
report 54316 "ML Clear X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var H: DotNet PermissionTestHelper; begin H := H.PermissionTestHelper(); H.Clear(); end; }
report 54317 "ML Dispose X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var H: DotNet PermissionTestHelper; begin H := H.PermissionTestHelper(); H.Dispose(); end; }
report 54318 "ML New X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var H: DotNet PermissionTestHelper; begin H := H.PermissionTestHelper(); end; }
report 54315 "ML DotDirect X" { ProcessingOnly = true; UseRequestPage = false; InherentPermissions = X; trigger OnPreReport() var H: DotNet PermissionTestHelper; begin H := H.PermissionTestHelper(); H.AddEffectivePermissionSet('ML SET'); end; }
codeunit 54320 "ML Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure Plain() begin Report.Run(Report::"ML Plain X", false); end;
    [Test] procedure Own() begin Report.Run(Report::"ML Own X", false); end;
    [Test] procedure Helper() begin Report.Run(Report::"ML Helper X", false); end;
    [Test] procedure TwoLevels() begin Report.Run(Report::"ML Deep X", false); end;
    [Test] procedure DotNetViaCodeunit() begin Report.Run(Report::"ML Dot X", false); end;
    [Test] procedure Clear() begin Report.Run(Report::"ML Clear X", false); end;
    [Test] procedure Dispose() begin Report.Run(Report::"ML Dispose X", false); end;
    [Test] procedure Constructor() begin Report.Run(Report::"ML New X", false); end;
    [Test] procedure DotNetDirect() begin Report.Run(Report::"ML DotDirect X", false); end;
}
"#;
    let rt = run_app(app);
    assert!(
        served(&rt, "Plain").expect("outcome"),
        "{:?}",
        result(&rt, "Plain").outcome
    );
    for t in [
        "Own",
        "Helper",
        "TwoLevels",
        "DotNetViaCodeunit",
        "DotNetDirect",
        "Clear",
        "Dispose",
        "Constructor",
    ] {
        let o = &result(&rt, t).outcome;
        assert!(
            matches!(o, Outcome::NotRun(why) if why.contains("a permission set is changed while the report runs")),
            "{t}: {o:?}"
        );
    }
}

/// Only a report is a declaring report here: a codeunit, a table or a page with `InherentPermissions = X` on the stack that assigns or
/// clears a set runs, as on main (`permission_writes.rs`, `ObjectAndIndirectInherentPermissions`).
#[test]
fn a_set_changed_under_a_codeunit_with_inherent_permissions_runs() {
    let app = r#"
dotnet { assembly("Microsoft.Dynamics.Nav.PermissionTestHelper") {
  type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { } } }
codeunit 54350 "MC Inherent" { InherentPermissions = X;
  procedure Change() var M: Codeunit "Permissions Mock"; H: DotNet PermissionTestHelper;
  begin M.Start(); M.SetExactPermissionSet('PX R'); M.Stop(); H := H.PermissionTestHelper(); H.Clear(); H.Dispose(); end; }
codeunit 54351 "MC Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure CodeunitChangesASet() var C: Codeunit "MC Inherent"; begin C.Change(); end;
}
"#;
    let rt = run_app(app);
    let o = &result(&rt, "CodeunitChangesASet").outcome;
    assert_eq!(*o, Outcome::Pass, "{o:?}");
}
