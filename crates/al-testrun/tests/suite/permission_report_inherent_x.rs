//! Execute on a report that declares `InherentPermissions = X`, under lowered permissions (assumption
//! `report-inherent-permissions-execute`, corpus PR 2075, `corpus-pr2075:"LT RI Report Execute"`): `Report.Run(Id)`,
//! `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` of a report with an RDLC layout and a dataset run under
//! one assigned set that grants no Execute; every other start of such a report is refused, because BC's answer there is not
//! measured. A report without the property keeps the denial (corpus:"LT Y24 Perm Execute" tdonly_report_run).

use super::permission_writes::run_main;
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};

const MAIN: &str = r#"
table 51600 "RX Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 51601 "RX Log"
{
    fields { field(1; Name; Text[50]) { } }
    keys { key(PK; Name) { Clustered = true; } }
}

permissionset 51600 "RX A" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD; }
permissionset 51601 "RX A2" { Assignable = true; Permissions = tabledata "RX Row" = R; }
permissionset 51602 "RX C" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD, report * = X, codeunit * = X; }

report 51610 "RX Plain"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'plain'; Log.Insert(); end;
}

report 51611 "RX X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51612 "RX Entitlements"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'e'; Log.Insert(); end;
}

report 51630 "RX Curr X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := CopyStr(CurrReport.ObjectId(false), 1, 50); Log.Insert(); end;
}

report 51631 "RX Quit X"
{
    UseRequestPage = true;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() begin CurrReport.Quit(); end;
}

report 51632 "RX Proc X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    procedure ObjId(): Text begin exit(CurrReport.ObjectId(false)); end;
    procedure View(var R: Record "RX Row") begin SetTableView(R); end;
    procedure UseRp(): Boolean begin exit(CurrReport.UseRequestPage()); end;
}

report 51613 "RX Processing Only X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51640 "RX PO X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { } }
    requestpage { layout { area(Content) { field(ReqText; ReqText) { ApplicationArea = All; } } } }
    var ReqText: Text;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51641 "RX PO E"
{
    ProcessingOnly = true;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { } }
    requestpage { layout { area(Content) { field(ReqText; ReqText) { ApplicationArea = All; } } } }
    var ReqText: Text;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51642 "RX PO B"
{
    ProcessingOnly = true;
    InherentPermissions = X; InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { } }
    requestpage { layout { area(Content) { field(ReqText; ReqText) { ApplicationArea = All; } } } }
    var ReqText: Text;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51643 "RX Pin E"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentEntitlements = X;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51644 "RX Pin B"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X; InherentEntitlements = X;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51789 "RX Request Page Ent"
{
    UseRequestPage = true;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'rp'; Log.Insert(); end;
}
report 51614 "RX Request Page X"
{
    UseRequestPage = true;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'rp'; Log.Insert(); end;
}

report 51615 "RX Lower X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = x;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'lx'; Log.Insert(); end;
}

report 51616 "RX RX"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = RX;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'rx'; Log.Insert(); end;
}

report 51617 "RX R"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = R;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'r'; Log.Insert(); end;
}

report 51790 "RX Init Log X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Record "RX Log"; begin Log.Name := 'init'; Log.Insert(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}

report 51801 "RX Permissions X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51802 "RX Use Temp X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { UseTemporary = true; column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51803 "RX Req Filter X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { RequestFilterFields = Id; column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51804 "RX Nested No Link X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } dataitem(Sub; "RX Row") { column(Id2; Id) { } } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51805 "RX Three Items X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(R1; "RX Row") { column(Id1; Id) { } } dataitem(R2; "RX Row") { column(Id2; Id) { } } dataitem(R3; "RX Row") { column(Id3; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51806 "RX No Item X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51807 "RX Local Proc X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    local procedure Hidden() begin end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51808 "RX Public Proc X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    procedure Visible() begin end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51809 "RX Caption Col X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { IncludeCaption = true; } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51810 "RX Labels X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    labels { Hello = 'Hello'; }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51811 "RX Default Layout X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51812 "RX Query Close X"
{
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    requestpage { layout { area(Content) { field(A; A) { ApplicationArea = All; } field(B; B) { ApplicationArea = All; } } } trigger OnOpenPage() begin end; trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end; }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    var A: Text[10]; B: Text[10];
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51813 "RX Pin Init X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnInitReport() begin end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51820 "RX R1 X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51821 "RX R2 X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = rimd;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51822 "RX R3 X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { IncludeCaption = true; } column(Twice; Twice(Id)) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    labels { LblHello = 'Hello'; }
    local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51823 "RX R4 X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = rimd;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { IncludeCaption = true; }
            column(Twice; Twice(Id)) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { LblHello = 'Hello'; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
    local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51824 "RX R4 E"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = rimd;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { IncludeCaption = true; }
            column(Twice; Twice(Id)) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { LblHello = 'Hello'; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
    local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51825 "RX R4 B"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = rimd;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { IncludeCaption = true; }
            column(Twice; Twice(Id)) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { LblHello = 'Hello'; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
    local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51826 "RX P1 X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    Permissions = tabledata "RX Log" = rimd;
    requestpage { layout { area(Content) { field(ReqNote; ReqNote) { ApplicationArea = All; } } } }
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Store(); end;
    local procedure Prepare() begin ReqNote := 'p'; end;
    local procedure Store() var Log: Record "RX Log"; begin Log.Name := 'store'; Log.Insert(); end;
    var ReqNote: Text[30];
}

report 51827 "RX P2 X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := Gl; Log.Insert(); end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
    var Gl: Text[30];
}

report 51828 "RX P4 X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            RequestFilterFields = Id;
            trigger OnAfterGetRecord() var Log: Record "RX Log"; begin Log.Name := 'rec'; Log.Insert(); end;
            trigger OnPostDataItem() var Log: Record "RX Log"; begin Log.Name := 'postdi'; Log.Insert(); end;
        }
    }
}

report 51829 "RX P5 X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset
    {
        dataitem(D1; "RX Row") { }
        dataitem(D2; "RX Row") { }
        dataitem(D3; "RX Row") { }
        dataitem(D4; "RX Row") { trigger OnAfterGetRecord() var Log: Record "RX Log"; begin Log.Name := 'd4'; Log.Insert(); end; }
    }
}

report 51830 "RX Grants A X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = rid;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51831 "RX Grants B X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = mi, tabledata "RX Log" = dr,
        tabledata "RX Row" = rimd;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51832 "RX Grants Obj X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r, codeunit * = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51833 "RX Grants Up X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = RIMD;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51834 "RX Grants Let X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = rx;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51835 "RX Grants Empty X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r,;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51836 "RX C1 X"
{
    UsageCategory = Tasks;
    ApplicationArea = All;
    Caption = 'RX C1';
    ProcessingOnly = true;
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = rid, tabledata "RX Row" = r;
    requestpage { layout { area(Content) { group(Options) { Caption = 'Options'; field(Verbose; Verbose) { ApplicationArea = All; Caption = 'Verbose'; ToolTip = 'More.'; } } } } }
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Finish(); end;
    procedure SetGuard(NewValue: Boolean) begin Guard := NewValue; end;
    local procedure Prepare() var Log: Record "RX Log"; begin if Guard then if not Confirm('Replace?') then CurrReport.Quit(); Log.Name := 'prepared'; Log.Insert(); end;
    local procedure Finish() var Log: Record "RX Log"; begin Log.Name := 'finished'; Log.Insert(); Message('done'); end;
    var Guard: Boolean; Verbose: Boolean;
}

report 51837 "RX C1 E"
{
    UsageCategory = Tasks;
    ApplicationArea = All;
    Caption = 'RX C1';
    ProcessingOnly = true;
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = rid, tabledata "RX Row" = r;
    requestpage { layout { area(Content) { group(Options) { Caption = 'Options'; field(Verbose; Verbose) { ApplicationArea = All; Caption = 'Verbose'; ToolTip = 'More.'; } } } } }
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Finish(); end;
    procedure SetGuard(NewValue: Boolean) begin Guard := NewValue; end;
    local procedure Prepare() var Log: Record "RX Log"; begin if Guard then if not Confirm('Replace?') then CurrReport.Quit(); Log.Name := 'prepared'; Log.Insert(); end;
    local procedure Finish() var Log: Record "RX Log"; begin Log.Name := 'finished'; Log.Insert(); Message('done'); end;
    var Guard: Boolean; Verbose: Boolean;
}

report 51838 "RX C1 B"
{
    UsageCategory = Tasks;
    ApplicationArea = All;
    Caption = 'RX C1';
    ProcessingOnly = true;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = rid, tabledata "RX Row" = r;
    requestpage { layout { area(Content) { group(Options) { Caption = 'Options'; field(Verbose; Verbose) { ApplicationArea = All; Caption = 'Verbose'; ToolTip = 'More.'; } } } } }
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Finish(); end;
    procedure SetGuard(NewValue: Boolean) begin Guard := NewValue; end;
    local procedure Prepare() var Log: Record "RX Log"; begin if Guard then if not Confirm('Replace?') then CurrReport.Quit(); Log.Name := 'prepared'; Log.Insert(); end;
    local procedure Finish() var Log: Record "RX Log"; begin Log.Name := 'finished'; Log.Insert(); Message('done'); end;
    var Guard: Boolean; Verbose: Boolean;
}

report 51839 "RX C2 X"
{
    UsageCategory = Documents;
    ApplicationArea = All;
    Caption = 'RX C2';
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r,
                  tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(1 .. 9));
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { Lbl1 = 'One'; Lbl2 = 'Two', Locked = true; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
}

report 51840 "RX C2 E"
{
    UsageCategory = Documents;
    ApplicationArea = All;
    Caption = 'RX C2';
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r,
                  tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(1 .. 9));
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { Lbl1 = 'One'; Lbl2 = 'Two', Locked = true; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
}

report 51841 "RX C2 B"
{
    UsageCategory = Documents;
    ApplicationArea = All;
    Caption = 'RX C2';
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rx.rdlc';
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r,
                  tabledata "RX Log" = r, tabledata "RX Row" = r, tabledata "RX Log" = r, tabledata "RX Row" = r;
    dataset
    {
        dataitem(Row; "RX Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(1 .. 9));
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RX Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    labels { Lbl1 = 'One'; Lbl2 = 'Two', Locked = true; }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
}

codeunit 51691 "RX Saver"
{
    procedure SaveDropped(ReportId: Integer; var Out: OutStream; RecVar: Variant)
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(RecVar);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, Out, Ref);
    end;

    procedure SaveUsed(ReportId: Integer; var Out: OutStream; RecVar: Variant): Boolean
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(RecVar);
        exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, Out, Ref));
    end;
}

report 51798 "RX Init Err X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() begin Error('init boom'); end;
}

report 51791 "RX Init Quit E"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Record "RX Log"; begin Log.Name := 'init'; Log.Insert(); CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}

report 51792 "RX Init Quit B"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Record "RX Log"; begin Log.Name := 'init'; Log.Insert(); CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}

report 51618 "RX Bare X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}

report 51619 "RX Empty X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'empty'; Log.Insert(); end;
}

report 51621 "RX Ext Base X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'ext'; Log.Insert(); end;
}

reportextension 51622 "RX Ext" extends "RX Ext Base X"
{
    dataset { add(Row) { column(IdAgain; Id) { } } }
}

report 51633 "RX Ext Curr X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'ec'; Log.Insert(); end;
}

reportextension 51634 "RX Ext Curr" extends "RX Ext Curr X"
{
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := CopyStr(CurrReport.ObjectId(false), 1, 50); Log.Insert(); end;
}

table 51602 "RX Log Other"
{
    fields { field(1; Number; Integer) { } }
    keys { key(PK; Number) { Clustered = true; } }
}

table 51603 "RX Row Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 51669 "RX Calc"
{
    procedure Value(): Integer begin exit(7); end;
}

// The columns read a codeunit, the log record is another table, the data item is another table: none is the probe's body.
report 51793 "RX Column Call X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } column(Calc; Calc.Value()) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    var Calc: Codeunit "RX Calc";
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51794 "RX Log Other X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log Other"; begin Log.Number := 1; Log.Insert(); end;
}

report 51795 "RX Row Other X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row Other") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51796 "RX Pre Rendering X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
    trigger OnPreRendering(var RenderingPayload: JsonObject) begin end;
}

report 51797 "RX Max Iteration X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { MaxIteration = 1; column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51635 "RX Other Body X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); CurrReport.Skip(); end;
}

report 51623 "RX Init X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() begin end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51624 "RX Ent Bare"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}

report 51625 "RX X Ent Lower"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = x;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51626 "RX X Ent R"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = R;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51627 "RX X Ent X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51628 "RX Post X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
    trigger OnPostReport() begin end;
}

report 51629 "RX Item Trigger X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } trigger OnAfterGetRecord() begin end; } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

codeunit 51620 "RX Cell"
{
    // Starts the cell's report from a codeunit of its own, as the probe does: the caller of the report is this code. The
    // session stays lowered at the end: a test may end so.
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "RX Row" temporary;
        OutS: OutStream;
        SaveResult: Boolean;

    procedure Saved(): Boolean
    begin
        exit(SaveResult);
    end;

    procedure Lowered(Role: Code[20]; Other: Code[20]; Which: Integer)
    var
        Seeded: Record "RX Row";
        Log: Record "RX Log";
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Mock.Start();
        if Other = '' then
            Mock.SetExactPermissionSet(Role)
        else begin
            Mock.SetExactPermissionSet(Role);
            Mock.Assign(Other);
        end;
        Op(Which);
    end;

    procedure Unrestricted(Which: Integer)
    var
        Seeded: Record "RX Row";
    begin
        Seeded.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Op(Which);
    end;

    procedure Rows(): Integer
    var
        Log: Record "RX Log";
    begin
        exit(Log.Count());
    end;

    local procedure Op(Which: Integer)
    var
        Result: Boolean;
        RunReport: Report "RX X";
        SaveReport: Report "RX X";
        BareReport: Report "RX Bare X";
        EntBare: Report "RX Ent Bare";
        PageVar: Report "RX Request Page X";
        XVar: Report "RX X";
        InitQuitVar: Report "RX Init Quit E";
        InitErrVar: Report "RX Init Err X";
        RefR: RecordRef;
        Saver: Codeunit "RX Saver";
        C1Var: Report "RX C1 X";
        P1Var: Report "RX P1 X";
        P2Var: Report "RX P2 X";
        InitLogVar: Report "RX Init Log X";
        POVar: Report "RX PO X";
        POBVar: Report "RX PO B";
        EVar: Report "RX Entitlements";
        BVar: Report "RX X Ent X";
        Ref: RecordRef;
        QuitVar: Report "RX Quit X";
        Ins: InStream;
        ProcVar: Report "RX Proc X";
        Answer: Text;
    begin
        case Which of
            50:
                Answer := Report.RunRequestPage(Report::"RX Request Page X");
            51:
                Answer := PageVar.RunRequestPage();
            52:
                Answer := Report.RunRequestPage(Report::"RX Request Page Ent");
            53:
                Answer := PageVar.ObjectId(false);
            77:
                PageVar.UseRequestPage(false);
            78:
                Answer := QuitVar.RunRequestPage();
            79:
                Answer := ProcVar.ObjId();
            80:
                ProcVar.View(Row);
            81:
                Result := ProcVar.UseRp();
            70:
                PageVar.SetTableView(Row);
            71:
                Result := PageVar.UseRequestPage();
            72:
                PageVar.Print('');
            73:
                Answer := PageVar.WordXmlPart(false);
            74:
                Answer := Report.WordXmlPart(Report::"RX Request Page X");
            75:
                Report.Print(Report::"RX Request Page X", '');
            76:
                Report.Run(Report::"RX Curr X");
            85:
                Report.Run(Report::"RX Ext Curr X");
            86:
                Report.Run(Report::"RX Other Body X");
            98:
                Report.Run(Report::"RX X", false);
            99:
                Report.Run(Report::"RX X", false, false);
            100:
                Report.Run(Report::"RX X", false, false, Row);
            101:
                Report.RunModal(Report::"RX X", false);
            102:
                Report.Run(Report::"RX Entitlements", false);
            103:
                Report.Run(Report::"RX X Ent X", false, false, Row);
            104:
                Report.Run(Report::"RX X", true);
            105:
                Report.Execute(Report::"RX X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>');
            106:
                Report.Execute(Report::"RX Entitlements", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>');
            107:
                XVar.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>');
            108:
                XVar.Execute('');
            109:
                Report.Print(Report::"RX X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>');
            110:
                Result := Report.SaveAs(Report::"RX X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>', ReportFormat::Pdf, OutS);
            111:
                begin
                    Ref.GetTable(Row);
                    Result := Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS, Ref);
                end;
            112:
                begin
                    Ref.GetTable(Row);
                    Result := Report.SaveAs(Report::"RX X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>', ReportFormat::Xml, OutS, Ref);
                end;
            113:
                Answer := Format(XVar.DefaultLayout());
            114:
                begin
                    EVar.SetTableView(Row);
                    EVar.UseRequestPage(false);
                    EVar.Run();
                end;
            115:
                begin
                    BVar.SetTableView(Row);
                    BVar.UseRequestPage(false);
                    BVar.RunModal();
                end;
            116:
                Report.Run(Report::"RX X", false, true);
            117:
                Report.Run(Report::"RX Entitlements", false, false, Row);
            120:
                Report.Run(Report::"RX Processing Only X", false);
            121:
                Report.RunModal(Report::"RX Processing Only X", false);
            122:
                Report.Run(Report::"RX Pin E", false);
            123:
                Report.RunModal(Report::"RX Pin B", false);
            124:
                Report.Execute(Report::"RX PO X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX PO X" id="51640"><Options /><DataItems /></ReportParameters>');
            125:
                Report.Execute(Report::"RX PO E", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX PO E" id="51641"><Options /><DataItems /></ReportParameters>');
            126:
                Report.Execute(Report::"RX PO B", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX PO B" id="51642"><Options /><DataItems /></ReportParameters>');
            127:
                Report.Execute(Report::"RX PO X", '');
            128:
                POVar.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RX PO X" id="51640"><Options /><DataItems /></ReportParameters>');
            129:
                Result := Report.SaveAs(Report::"RX PO X", '', ReportFormat::Xml, OutS);
            130:
                Report.Run(Report::"RX PO X", false);
            131:
                Report.Run(Report::"RX PO E", false, false, Row);
            132:
                begin
                    POVar.SetTableView(Row);
                    POVar.UseRequestPage(false);
                    POVar.Run();
                end;
            133:
                begin
                    POBVar.SetTableView(Row);
                    POBVar.UseRequestPage(false);
                    POBVar.RunModal();
                end;
            134:
                POVar.Run();
            135:
                Report.Run(Report::"RX PO X");
            136:
                Report.RunModal(Report::"RX PO E");
            137:
                Report.Run(Report::"RX Pin E");
            138:
                Report.Run(Report::"RX PO B");
            149:
                Report.Run(Report::"RX Column Call X");
            150:
                Report.Run(Report::"RX Log Other X");
            151:
                Report.Run(Report::"RX Row Other X");
            139:
                Report.Run(Report::"RX Init Log X");
            140:
                Report.Execute(Report::"RX Init Log X", '');
            141:
                Report.Run(Report::"RX Init Quit E");
            142:
                Report.Execute(Report::"RX Init Quit E", '');
            143:
                Report.Run(Report::"RX Init Quit B");
            144:
                Report.Execute(Report::"RX Init Quit B", '');
            145:
                Report.Execute(Report::"RX X", 'plain text');
            146:
                begin
                    Ref.GetTable(Row);
                    Report.Execute(Report::"RX X", '', Ref);
                end;
            147:
                begin
                    Ref.GetTable(Row);
                    Report.Execute(Report::"RX X", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RX X" id="51611"><Options /><DataItems /></ReportParameters>', Ref);
                end;
            148:
                XVar.Execute('plain text');
            152:
                InitQuitVar.Run();
            160:
                Report.Run(Report::"RX Permissions X");
            161:
                Report.Run(Report::"RX Use Temp X");
            162:
                Report.Run(Report::"RX Req Filter X");
            163:
                Report.Run(Report::"RX Nested No Link X");
            164:
                Report.Run(Report::"RX Three Items X");
            165:
                Report.Run(Report::"RX No Item X");
            166:
                Report.Run(Report::"RX Local Proc X");
            167:
                Report.Run(Report::"RX Public Proc X");
            168:
                Report.Run(Report::"RX Caption Col X");
            169:
                Report.Run(Report::"RX Labels X");
            170:
                Report.Run(Report::"RX Default Layout X");
            171:
                Report.Run(Report::"RX Query Close X", false);
            174:
                Result := Report.SaveAs(Report::"RX R1 X", '', ReportFormat::Xml, OutS);
            175:
                Result := Report.SaveAs(Report::"RX R2 X", '', ReportFormat::Xml, OutS);
            176:
                Result := Report.SaveAs(Report::"RX R3 X", '', ReportFormat::Xml, OutS);
            177:
                Result := Report.SaveAs(Report::"RX R4 X", '', ReportFormat::Xml, OutS);
            178:
                Result := Report.SaveAs(Report::"RX R4 E", '', ReportFormat::Xml, OutS);
            179:
                Result := Report.SaveAs(Report::"RX R4 B", '', ReportFormat::Xml, OutS);
            180:
                begin RefR.Open(Database::"RX Row"); RefR.Field(1).SetRange(1); Result := Report.SaveAs(Report::"RX R4 E", '', ReportFormat::Xml, OutS, RefR); end;
            181:
                begin RefR.Open(Database::"RX Row"); RefR.Field(1).SetRange(1); Result := Report.SaveAs(Report::"RX R4 B", '', ReportFormat::Xml, OutS, RefR); end;
            182:
                Report.Run(Report::"RX R4 X", false);
            183:
                Result := Report.SaveAs(Report::"RX R4 X", '', ReportFormat::Pdf, OutS);
            184:
                Report.Run(Report::"RX P1 X", false);
            185:
                P1Var.Run();
            186:
                begin P2Var.SetGlobal('G'); P2Var.UseRequestPage(false); P2Var.Run(); end;
            187:
                Report.Run(Report::"RX P2 X", false);
            188:
                Report.Run(Report::"RX P4 X", false);
            189:
                Report.Run(Report::"RX P5 X", false);
            190:
                Result := Report.SaveAs(Report::"RX Grants A X", '', ReportFormat::Xml, OutS);
            191:
                Result := Report.SaveAs(Report::"RX Grants B X", '', ReportFormat::Xml, OutS);
            192:
                Result := Report.SaveAs(Report::"RX Grants Obj X", '', ReportFormat::Xml, OutS);
            193:
                Result := Report.SaveAs(Report::"RX Grants Up X", '', ReportFormat::Xml, OutS);
            194:
                Result := Report.SaveAs(Report::"RX Grants Let X", '', ReportFormat::Xml, OutS);
            195:
                Result := Report.SaveAs(Report::"RX Grants Empty X", '', ReportFormat::Xml, OutS);
            196:
                Report.Run(Report::"RX C1 X", false);
            197:
                Report.Run(Report::"RX C1 E", false);
            198:
                Report.Run(Report::"RX C1 B", false);
            199:
                begin C1Var.SetGuard(true); C1Var.UseRequestPage(false); C1Var.Run(); end;
            200:
                Result := Report.SaveAs(Report::"RX C2 X", '', ReportFormat::Xml, OutS);
            201:
                Result := Report.SaveAs(Report::"RX C2 E", '', ReportFormat::Xml, OutS);
            202:
                Result := Report.SaveAs(Report::"RX C2 B", '', ReportFormat::Xml, OutS);
            203:
                Saver.SaveDropped(Report::"RX C2 X", OutS, Row);
            204:
                Saver.SaveDropped(Report::"RX C2 E", OutS, Row);
            205:
                Result := Saver.SaveUsed(Report::"RX C2 B", OutS, Row);
            206:
                Report.SaveAs(Report::"RX C2 X", '', ReportFormat::Xml, OutS);
            207:
                Result := Report.SaveAs(Report::"RX C1 X", '', ReportFormat::Xml, OutS);
            208:
                Report.Run(Report::"RX C2 X", false);
            172:
                Report.Run(Report::"RX Pin Init X", false);
            157:
                InitErrVar.Run();
            158:
                InitLogVar.Run();
            153:
                Report.Run(Report::"RX Pre Rendering X");
            154:
                Report.Run(Report::"RX Max Iteration X");
            155:
                Report.Run(Report::"RX Post X");
            156:
                Report.Run(Report::"RX Item Trigger X");
            95:
                Report.Run(Report::"RX X Ent X");
            96:
                Report.Execute(Report::"RX X Ent X", '');
            97:
                Report.Execute(Report::"RX Entitlements", '');
            54:
                Result := Report.RdlcLayout(Report::"RX Request Page X", Ins);
            87:
                Result := PageVar.RdlcLayout(Ins);
            88:
                Answer := Report.DefaultLayout(Report::"RX Request Page X");
            89:
                Answer := Format(Report.GetSubstituteReportId(Report::"RX Request Page X"));
            90:
                Answer := Format(PageVar.Language());
            91:
                Answer := PageVar.FormatRegion();
            1:
                Report.Run(Report::"RX X");
            2:
                Report.RunModal(Report::"RX X");
            3:
                begin
                    Result := Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
                    SaveResult := Result;
                end;
            4:
                Report.Run(Report::"RX Plain");
            5:
                Report.Run(Report::"RX Entitlements");
            6:
                Report.Run(Report::"RX X", false);
            7:
                Report.Execute(Report::"RX X", '');
            8:
                begin
                    RunReport.UseRequestPage(false);
                    RunReport.Run();
                end;
            9:
                Report.Run(Report::"RX Processing Only X");
            10:
                Report.Run(Report::"RX Request Page X");
            11:
                Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
            13:
                Result := SaveReport.SaveAs('', ReportFormat::Xml, OutS);
            14:
                Report.Run(Report::"RX Lower X");
            15:
                Report.Run(Report::"RX RX");
            16:
                Report.Run(Report::"RX R");
            17:
                Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Xml, OutS);
            18:
                Result := BareReport.SaveAs('', ReportFormat::Xml, OutS);
            19:
                Result := Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Html, OutS);
            20:
                Result := Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Xml, OutS);
            21:
                Report.Run(Report::"RX Empty X");
            22:
                Report.Run(Report::"RX Ext Base X");
            23:
                Report.Run(Report::"RX Init X");
            24:
                Report.RunModal(Report::"RX Init X");
            25:
                Result := Report.SaveAs(Report::"RX Init X", '', ReportFormat::Xml, OutS);
            26:
                Result := Report.SaveAs(Report::"RX Ent Bare", '', ReportFormat::Xml, OutS);
            27:
                Report.SaveAs(Report::"RX Ent Bare", '', ReportFormat::Xml, OutS);
            28:
                Result := EntBare.SaveAs('', ReportFormat::Xml, OutS);
            29:
                Report.Run(Report::"RX Ent Bare");
            30:
                Report.Run(Report::"RX X Ent Lower");
            31:
                Report.Run(Report::"RX X Ent R");
            32:
                Report.Run(Report::"RX X Ent X");
            33:
                Result := Report.SaveAs(Report::"RX X Ent Lower", '', ReportFormat::Xml, OutS);
            34:
                Report.Run(Report::"RX Post X");
            35:
                Report.Run(Report::"RX Item Trigger X");
            37:
                begin
                    Result := Report.SaveAs(Report::"RX Entitlements", '', ReportFormat::Xml, OutS);
                    SaveResult := Result;
                end;
            38:
                Report.RunModal(Report::"RX Ent Bare");
            39:
                Report.RunModal(Report::"RX Entitlements");
            40:
                begin
                    Result := Report.SaveAs(Report::"RX X Ent X", '', ReportFormat::Xml, OutS);
                    SaveResult := Result;
                end;
        end;
        if Result then;
    end;
}

codeunit 51630 "RX T01" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 1); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51631 "RX T02" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 2); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51632 "RX T03" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 3); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); if not Cell.Saved() then Error('SaveAs answered false'); end; }
codeunit 51621 "RX T90" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_EntX() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 32); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51622 "RX T91" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_X_EntX() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 40); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); if not Cell.Saved() then Error('false'); end; }
codeunit 51623 "RX T93" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_Entitlements_False() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 37); if Cell.Rows() <> 0 then Error('rows %1', Cell.Rows()); if Cell.Saved() then Error('true'); end; }
codeunit 51633 "RX T04" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_Plain_Denied() var Cell: Codeunit "RX Cell"; begin asserterror Cell.Lowered('RX A', '', 4); Error(GetLastErrorText() + '|' + GetLastErrorCode()); end; }
codeunit 51634 "RX T05" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_Entitlements_Denied() var Cell: Codeunit "RX Cell"; begin asserterror Cell.Lowered('RX A', '', 5); Error(GetLastErrorText() + '|' + GetLastErrorCode()); end; }
codeunit 51635 "RX T06" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_TwoSets() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', 'RX A2', 1); end; }
codeunit 51695 "RX T95" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_Ent_TwoSets() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', 'RX A2', 5); end; }
codeunit 51696 "RX T96" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_Ent_TwoSets() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', 'RX A2', 39); end; }
codeunit 51697 "RX T97" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_Ent_TwoSets() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', 'RX A2', 37); end; }
codeunit 51636 "RX T07" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_RequestWindow() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 6); end; }
codeunit 51637 "RX T08" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Execute_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 7); end; }
codeunit 51638 "RX T09" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_Variable() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 8); end; }
codeunit 51639 "RX T10" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_ProcessingOnly() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 9); end; }
codeunit 51640 "RX T11" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_RequestPage() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 10); end; }
codeunit 51641 "RX T12" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_X_ResultDropped() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 11); end; }
codeunit 51643 "RX T14" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_X_Variable() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 13); end; }
codeunit 51646 "RX T17" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_LowerCase() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 14); end; }
codeunit 51647 "RX T18" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_RX() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 15); end; }
codeunit 51648 "RX T19" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_R() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 16); end; }
codeunit 51649 "RX T20" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_Bare_ResultDropped() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 17); end; }
codeunit 51650 "RX T21" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_Bare_Variable() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 18); end; }
codeunit 51651 "RX T22" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_Bare_Html() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 19); end; }
codeunit 51653 "RX T24" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_EmptyDataset() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 21); end; }
codeunit 51654 "RX T25" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_WithReportExtension() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 22); end; }
codeunit 51790 "RX T90b" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Execute_X_ExecuteGranted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 7); end; }
codeunit 51791 "RX T91b" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_RequestWindow_ExecuteGranted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 6); end; }
codeunit 51792 "RX T92a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 50); end; }
codeunit 51793 "RX T93a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_X_Denied() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 50); end; }
codeunit 51794 "RX T94a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_XVariable_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 51); end; }
codeunit 51795 "RX T95a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_XVariable_Denied() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 51); end; }
codeunit 51796 "RX T96a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_Ent_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 52); end; }
codeunit 51810 "RX R70" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SetTableView_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 70); end; }
codeunit 51811 "RX U70" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SetTableView_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(70); end; }
codeunit 51812 "RX R71" { Subtype = Test; TestPermissions = Disabled; [Test] procedure UseRequestPageGetter_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 71); end; }
codeunit 51813 "RX U71" { Subtype = Test; TestPermissions = Disabled; [Test] procedure UseRequestPageGetter_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(71); end; }
codeunit 51814 "RX R72" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PrintVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 72); end; }
codeunit 51815 "RX U72" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PrintVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(72); end; }
codeunit 51816 "RX R73" { Subtype = Test; TestPermissions = Disabled; [Test] procedure WordXmlPartVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 73); end; }
codeunit 51817 "RX U73" { Subtype = Test; TestPermissions = Disabled; [Test] procedure WordXmlPartVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(73); end; }
codeunit 51818 "RX R74" { Subtype = Test; TestPermissions = Disabled; [Test] procedure WordXmlPartStatic_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 74); end; }
codeunit 51819 "RX U74" { Subtype = Test; TestPermissions = Disabled; [Test] procedure WordXmlPartStatic_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(74); end; }
codeunit 51820 "RX R75" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PrintStatic_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 75); end; }
codeunit 51821 "RX U75" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PrintStatic_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(75); end; }
codeunit 51822 "RX R76" { Subtype = Test; TestPermissions = Disabled; [Test] procedure CurrReportObjectId_Running() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 76); end; }
codeunit 51830 "RX V50" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageStatic_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 50); end; }
codeunit 51831 "RX W50" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageStatic_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(50); end; }
codeunit 51832 "RX V51" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 51); end; }
codeunit 51833 "RX W51" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(51); end; }
codeunit 51834 "RX V53" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ObjectId_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 53); end; }
codeunit 51835 "RX W53" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ObjectId_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(53); end; }
codeunit 51836 "RX V77" { Subtype = Test; TestPermissions = Disabled; [Test] procedure UseRequestPageSetter_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 77); end; }
codeunit 51837 "RX W77" { Subtype = Test; TestPermissions = Disabled; [Test] procedure UseRequestPageSetter_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(77); end; }
codeunit 51838 "RX V78" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageQuit_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 78); end; }
codeunit 51839 "RX W78" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPageQuit_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(78); end; }
codeunit 51840 "RX V79" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcObjectId_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 79); end; }
codeunit 51841 "RX W79" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcObjectId_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(79); end; }
codeunit 51842 "RX V80" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcSetTableView_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 80); end; }
codeunit 51843 "RX W80" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcSetTableView_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(80); end; }
codeunit 51844 "RX V81" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcUseRequestPage_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 81); end; }
codeunit 51845 "RX W81" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ProcUseRequestPage_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(81); end; }
codeunit 51846 "RX W76" { Subtype = Test; TestPermissions = Disabled; [Test] procedure CurrReportObjectId_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(76); end; }
codeunit 51860 "RX V85" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExtCurrReportObjectId_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 85); end; }
codeunit 51861 "RX W85" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExtCurrReportObjectId_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(85); end; }
codeunit 51862 "RX V86" { Subtype = Test; TestPermissions = Disabled; [Test] procedure OtherBody_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 86); end; }
codeunit 51870 "RX L54" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RdlcLayoutStatic_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 54); end; }
codeunit 51871 "RX L87" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RdlcLayoutVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 87); end; }
codeunit 51872 "RX L88" { Subtype = Test; TestPermissions = Disabled; [Test] procedure DefaultLayoutStatic_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 88); end; }
codeunit 51873 "RX L89" { Subtype = Test; TestPermissions = Disabled; [Test] procedure GetSubstituteReportId_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 89); end; }
codeunit 51874 "RX L90" { Subtype = Test; TestPermissions = Disabled; [Test] procedure LanguageVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 90); end; }
codeunit 51875 "RX L91" { Subtype = Test; TestPermissions = Disabled; [Test] procedure FormatRegionVariable_Restricted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 91); end; }
codeunit 51880 "RX X54" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RdlcLayoutStatic_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(54); end; }
codeunit 51881 "RX X87" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RdlcLayoutVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(87); end; }
codeunit 51882 "RX X88" { Subtype = Test; TestPermissions = Disabled; [Test] procedure DefaultLayoutStatic_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(88); end; }
codeunit 51883 "RX X89" { Subtype = Test; TestPermissions = Disabled; [Test] procedure GetSubstituteReportId_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(89); end; }
codeunit 51884 "RX X90" { Subtype = Test; TestPermissions = Disabled; [Test] procedure LanguageVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(90); end; }
codeunit 51885 "RX X91" { Subtype = Test; TestPermissions = Disabled; [Test] procedure FormatRegionVariable_Unrestricted() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(91); end; }
codeunit 51886 "RX Y1" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(1); end; }
codeunit 51887 "RX Y2" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(2); end; }
codeunit 51888 "RX Y3" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAsXml_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(3); end; }
codeunit 51889 "RX Y5" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(5); end; }
codeunit 51890 "RX Y6" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_WindowArg_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(6); end; }
codeunit 51891 "RX Y7" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Execute_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(7); end; }
codeunit 51892 "RX Y9" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_ProcessingOnly_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(9); end; }
codeunit 51893 "RX Y11" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_ResultDropped_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(11); end; }
codeunit 51894 "RX Y14" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_LowerX_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(14); end; }
codeunit 51895 "RX Y13" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAsVariable_Bare_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(13); end; }
codeunit 51905 "RX Z95" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(95); end; }
codeunit 51906 "RX Z96" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Execute_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(96); end; }
codeunit 51907 "RX Z97" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Execute_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(97); end; }
codeunit 51910 "RX W98" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(98); end; }
codeunit 51911 "RX W99" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalseFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(99); end; }
codeunit 51912 "RX W100" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalseFalseRec_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(100); end; }
codeunit 51913 "RX W101" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModalIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(101); end; }
codeunit 51914 "RX W102" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalse_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(102); end; }
codeunit 51915 "RX W103" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalseFalseRec_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(103); end; }
codeunit 51916 "RX W104" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdTrue_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(104); end; }
codeunit 51917 "RX W105" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(105); end; }
codeunit 51918 "RX W106" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteParams_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(106); end; }
codeunit 51919 "RX W107" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteVarParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(107); end; }
codeunit 51920 "RX W108" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteVarEmpty_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(108); end; }
codeunit 51921 "RX W109" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PrintParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(109); end; }
codeunit 51922 "RX W110" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAsPdfParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(110); end; }
codeunit 51923 "RX W111" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAsXmlRecRef_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(111); end; }
codeunit 51924 "RX W112" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAsXmlParamsRecRef_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(112); end; }
codeunit 51925 "RX W113" { Subtype = Test; TestPermissions = Disabled; [Test] procedure DefaultLayoutVar_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(113); end; }
codeunit 51926 "RX W114" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ViewChainRun_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(114); end; }
codeunit 51927 "RX W115" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ViewChainRunModal_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(115); end; }
codeunit 51928 "RX W116" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunSystemPrinterTrue_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(116); end; }
codeunit 51929 "RX W117" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunIdFalseFalseRec_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(117); end; }
codeunit 51930 "RX P120" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinRunIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(120); end; }
codeunit 51931 "RX P121" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinRunModalIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(121); end; }
codeunit 51932 "RX P122" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinRunIdFalse_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(122); end; }
codeunit 51933 "RX P123" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinRunModalIdFalse_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(123); end; }
codeunit 51934 "RX P124" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoExecuteParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(124); end; }
codeunit 51935 "RX P125" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoExecuteParams_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(125); end; }
codeunit 51936 "RX P126" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoExecuteParams_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(126); end; }
codeunit 51937 "RX P127" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoExecuteEmpty_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(127); end; }
codeunit 51938 "RX P128" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoExecuteVarParams_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(128); end; }
codeunit 51939 "RX P129" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoSaveAsXml_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(129); end; }
codeunit 51940 "RX P130" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoRunIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(130); end; }
codeunit 51941 "RX P131" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoRunIdFalseFalseRec_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(131); end; }
codeunit 51942 "RX P132" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoViewChainRun_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(132); end; }
codeunit 51943 "RX P133" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoViewChainRunModal_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(133); end; }
codeunit 51944 "RX P134" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PoVarRunPageShown_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(134); end; }
codeunit 51945 "RX P137" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinRunBare_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(137); end; }
codeunit 51946 "RX P135" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('OkX')] procedure PoRequestPageOk_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(135); end; [RequestPageHandler] procedure OkX(var R: TestRequestPage "RX PO X") begin R.OK().Invoke(); end; }
codeunit 51947 "RX P136" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('CancelE')] procedure PoRunModalRequestPageCancel_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(136); end; [RequestPageHandler] procedure CancelE(var R: TestRequestPage "RX PO E") begin R.Cancel().Invoke(); end; }
codeunit 51948 "RX P138" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('PreviewB')] procedure PoRequestPagePreview_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(138); end; [RequestPageHandler] procedure PreviewB(var R: TestRequestPage "RX PO B") begin R.Preview().Invoke(); end; }
codeunit 51971 "RX V149" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ColumnCall_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 149); end; }
codeunit 51972 "RX V150" { Subtype = Test; TestPermissions = Disabled; [Test] procedure LogOtherTable_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 150); end; }
codeunit 51973 "RX V151" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RowOtherTable_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 151); end; }
codeunit 51974 "RX V152" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitQuitE_Variable_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(152); end; }
codeunit 51981 "RX V160" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Permissions_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(160); end; }
codeunit 51982 "RX V161" { Subtype = Test; TestPermissions = Disabled; [Test] procedure UseTemporary_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(161); end; }
codeunit 51983 "RX V162" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RequestFilterFields_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(162); end; }
codeunit 51984 "RX V163" { Subtype = Test; TestPermissions = Disabled; [Test] procedure NestedWithoutLink_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(163); end; }
codeunit 51985 "RX V164" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ThreeItems_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(164); end; }
codeunit 51986 "RX V165" { Subtype = Test; TestPermissions = Disabled; [Test] procedure NoDataItem_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(165); end; }
codeunit 51987 "RX V166" { Subtype = Test; TestPermissions = Disabled; [Test] procedure LocalProcedure_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(166); end; }
codeunit 51988 "RX V167" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PublicProcedure_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(167); end; }
codeunit 51989 "RX V168" { Subtype = Test; TestPermissions = Disabled; [Test] procedure CaptionColumn_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(168); end; }
codeunit 51990 "RX V169" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Labels_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(169); end; }
codeunit 51991 "RX V170" { Subtype = Test; TestPermissions = Disabled; [Test] procedure DefaultLayout_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(170); end; }
codeunit 51992 "RX V171" { Subtype = Test; TestPermissions = Disabled; [Test] procedure OnQueryClosePage_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(171); end; }
codeunit 51994 "RX V174" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R1_SaveXml_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(174); end; }
codeunit 51995 "RX V175" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R2_SaveXml_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(175); end; }
codeunit 51996 "RX V176" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R3_SaveXml_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(176); end; }
codeunit 51997 "RX V177" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SaveXml_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(177); end; }
codeunit 51998 "RX V178" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SaveXml_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(178); end; }
codeunit 51999 "RX V179" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SaveXml_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(179); end; }
codeunit 52000 "RX V180" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SaveXmlRef_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(180); end; }
codeunit 52001 "RX V181" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SaveXmlRef_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(181); end; }
codeunit 52002 "RX V182" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_Run_Static_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(182); end; }
codeunit 52003 "RX V183" { Subtype = Test; TestPermissions = Disabled; [Test] procedure R4_SavePdf_Static_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(183); end; }
codeunit 52004 "RX V184" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P1_RunIdFalse_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(184); end; }
codeunit 52005 "RX V185" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P1_Variable_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(185); end; }
codeunit 52006 "RX V186" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P2_Variable_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(186); end; }
codeunit 52007 "RX V187" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P2_Static_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(187); end; }
codeunit 52008 "RX V188" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P4_RunIdFalse_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(188); end; }
codeunit 52009 "RX V189" { Subtype = Test; TestPermissions = Disabled; [Test] procedure P5_RunIdFalse_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(189); end; }
codeunit 52010 "RX V190" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_Several_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(190); end; }
codeunit 52011 "RX V191" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_LettersOutOfOrder_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(191); end; }
codeunit 52012 "RX V192" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_ObjectGrant_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(192); end; }
codeunit 52013 "RX V193" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_Uppercase_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(193); end; }
codeunit 52014 "RX V194" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_OtherLetter_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(194); end; }
codeunit 52015 "RX V195" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Grants_EmptyEntry_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(195); end; }
codeunit 52016 "RX V196" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('MsgH')] procedure C1_RunIdFalse_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(196); end; [MessageHandler] procedure MsgH(Msg: Text[1024]) begin end; }
codeunit 52017 "RX V197" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('MsgH')] procedure C1_RunIdFalse_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(197); end; [MessageHandler] procedure MsgH(Msg: Text[1024]) begin end; }
codeunit 52018 "RX V198" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('MsgH')] procedure C1_RunIdFalse_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(198); end; [MessageHandler] procedure MsgH(Msg: Text[1024]) begin end; }
codeunit 52019 "RX V199" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('MsgH,CfYes')] procedure C1_Variable_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(199); end; [MessageHandler] procedure MsgH(Msg: Text[1024]) begin end; [ConfirmHandler] procedure CfYes(Question: Text[1024]; var Reply: Boolean) begin Reply := true; end; }
codeunit 52020 "RX V200" { Subtype = Test; TestPermissions = Disabled; [Test] procedure C2_SaveXml_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(200); end; }
codeunit 52021 "RX V201" { Subtype = Test; TestPermissions = Disabled; [Test] procedure C2_SaveXml_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(201); end; }
codeunit 52022 "RX V202" { Subtype = Test; TestPermissions = Disabled; [Test] procedure C2_SaveXml_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(202); end; }
codeunit 52023 "RX V203" { Subtype = Test; TestPermissions = Disabled; [Test] procedure S1_Dropped_HelperRef_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(203); end; }
codeunit 52024 "RX V204" { Subtype = Test; TestPermissions = Disabled; [Test] procedure S1_Dropped_HelperRef_E_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(204); end; }
codeunit 52025 "RX V205" { Subtype = Test; TestPermissions = Disabled; [Test] procedure S1_Used_HelperRef_B_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(205); end; }
codeunit 52026 "RX V206" { Subtype = Test; TestPermissions = Disabled; [Test] procedure S1_Dropped_NoRef_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(206); end; }
codeunit 52027 "RX V207" { Subtype = Test; TestPermissions = Disabled; [Test] procedure C1_SaveXml_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(207); end; }
codeunit 52028 "RX V208" { Subtype = Test; TestPermissions = Disabled; [Test] procedure C2_Run_Static_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(208); end; }
codeunit 52040 "RX V209" { Subtype = Test; TestPermissions = Disabled; [Test] procedure S1_Dropped_HelperRef_Lowered() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', '', 203); end; }
codeunit 51993 "RX V172" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PinWithInit_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(172); end; }
codeunit 51979 "RX V157" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitErr_Variable_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(157); end; }
codeunit 51980 "RX V158" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitLog_Variable_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(158); end; }
codeunit 51975 "RX V153" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PreRendering_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(153); end; }
codeunit 51976 "RX V154" { Subtype = Test; TestPermissions = Disabled; [Test] procedure MaxIteration_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(154); end; }
codeunit 51977 "RX V155" { Subtype = Test; TestPermissions = Disabled; [Test] procedure PostReport_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(155); end; }
codeunit 51978 "RX V156" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ItemTriggers_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(156); end; }
codeunit 51961 "RX V139" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitX_Run_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(139); end; }
codeunit 51962 "RX V140" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitX_Execute_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(140); end; }
codeunit 51963 "RX V141" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitQuitE_Run_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(141); end; }
codeunit 51964 "RX V142" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitQuitE_Execute_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(142); end; }
codeunit 51965 "RX V143" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitQuitB_Run_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(143); end; }
codeunit 51966 "RX V144" { Subtype = Test; TestPermissions = Disabled; [Test] procedure InitQuitB_Execute_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(144); end; }
codeunit 51967 "RX V145" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecutePlainText_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(145); end; }
codeunit 51968 "RX V146" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteRecRef_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(146); end; }
codeunit 51969 "RX V147" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteParamsRecRef_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(147); end; }
codeunit 51970 "RX V148" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ExecuteVarPlainText_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(148); end; }
codeunit 51960 "RX P139" { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('Returns')] procedure PoHandlerReturns_X_Unr() var Cell: Codeunit "RX Cell"; begin Cell.Unrestricted(135); end; [RequestPageHandler] procedure Returns(var R: TestRequestPage "RX PO X") begin end; }
codeunit 51798 "RX T98a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure ObjectId_XVariable_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 53); end; }
codeunit 51799 "RX T99a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RdlcLayout_X_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 54); end; }
codeunit 51797 "RX T97a" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunRequestPage_Ent_Denied() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 52); end; }
codeunit 51645 "RX T16" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_ExecuteGranted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX C', '', 1); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51670 "RX T51670" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_InitReport_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 23); end; }
codeunit 51671 "RX T51671" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_InitReport_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 24); end; }
codeunit 51672 "RX T51672" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_InitReport_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 25); end; }
codeunit 51673 "RX T51673" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_EntBare() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 26); end; }
codeunit 51674 "RX T51674" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_EntBare_Dropped() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 27); end; }
codeunit 51675 "RX T51675" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_EntBare_Variable() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 28); end; }
codeunit 51676 "RX T51676" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_EntBare() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 29); end; }
codeunit 51677 "RX T51677" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_EntLower() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 30); end; }
codeunit 51678 "RX T51678" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_X_EntR() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 31); end; }
codeunit 51679 "RX T51679" { Subtype = Test; TestPermissions = Disabled; [Test] procedure SaveAs_X_EntLower() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 33); end; }
codeunit 51680 "RX T51680" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_PostReport_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 34); end; }
codeunit 51681 "RX T51681" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Run_ItemTrigger_X() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 35); end; }
codeunit 51682 "RX T51682" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_EntBare() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX A', '', 38); end; }
codeunit 51694 "RX T94" { Subtype = Test; TestPermissions = Disabled; [Test] procedure RunModal_Entitlements_Denied() var Cell: Codeunit "RX Cell"; begin asserterror Cell.Lowered('RX A', '', 39); Error(GetLastErrorText() + '|' + GetLastErrorCode()); end; }
"#;

static RUN_LOCK: std::sync::Mutex<()> = std::sync::Mutex::new(());

/// One app run: the runs of this file lower the session's permissions and do not overlap, and a refused test of an earlier
/// run on this thread may have left the thread's instance stamp set, so a run starts from a cleared one.
pub(super) fn run_app(app: &str) -> CorpusRuntime {
    let _one_at_a_time = RUN_LOCK.lock();
    al_builtins::value::set_born_restricted(false);
    run_main(app, &RunOptions::default())
}

fn results() -> &'static CorpusRuntime {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| run_app(MAIN))
}

fn result(test: &str) -> &'static al_testrun::runtime::TestResult {
    results()
        .results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
}

/// The test ran and passed through the assumption.
fn served(test: &str) {
    let r = result(test);
    assert_eq!(r.outcome, Outcome::Pass, "{test}");
    assert!(
        r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{test}: {:?}",
        r.assumptions
    );
}

/// The test is refused: a form no probe measured, under a set that grants Execute (no denial happened).
fn refused_granted(test: &str) {
    match &result(test).outcome {
        Outcome::NotRun(why) => assert!(
            why.contains("in a form no probe measured under a set that grants Execute"),
            "{test}: {why}"
        ),
        o => panic!("{test}: {o:?}"),
    }
}

/// The test is refused for the report's property.
fn refused(test: &str) {
    match &result(test).outcome {
        Outcome::NotRun(why) => assert!(
            why.contains("declares InherentPermissions or InherentEntitlements, outside the starts served"),
            "{test}: {why}"
        ),
        o => panic!("{test}: {o:?}"),
    }
}

/// A request page alone (`RunRequestPage`, static and variable) of a report that declares either property is refused as on main, under a set
/// that grants Execute and under one that does not: no start gate decides it, and the page opens nothing.
#[test]
fn a_request_page_alone_of_a_declaring_report_is_refused_as_on_main() {
    for (test, name, property) in [
        ("RunRequestPage_X_Granted", "RX Request Page X", "inherentpermissions"),
        ("RunRequestPage_X_Denied", "RX Request Page X", "inherentpermissions"),
        (
            "RunRequestPage_XVariable_Granted",
            "RX Request Page X",
            "inherentpermissions",
        ),
        (
            "RunRequestPage_XVariable_Denied",
            "RX Request Page X",
            "inherentpermissions",
        ),
        (
            "RunRequestPage_Ent_Granted",
            "RX Request Page Ent",
            "inherententitlements",
        ),
        (
            "RunRequestPage_Ent_Denied",
            "RX Request Page Ent",
            "inherententitlements",
        ),
    ] {
        match &result(test).outcome {
            Outcome::NotRun(why) => {
                assert_eq!(
                    why,
                    &format!("Report \"{name}\": report property {property} is not supported yet"),
                    "{test}"
                )
            }
            o => panic!("{test}: {o:?}"),
        }
    }
}

/// A use of a declaring report that is no start (`ObjectId` of a variable) is refused as on main, under a set that grants Execute; the
/// layout getters read no schema, so they are not refused for the property, as on main.
#[test]
fn a_use_that_is_no_start_of_a_declaring_report_is_refused_as_on_main() {
    match &result("ObjectId_XVariable_Granted").outcome {
        Outcome::NotRun(why) => assert_eq!(
            why,
            "Report \"RX Request Page X\": report property inherentpermissions is not supported yet"
        ),
        o => panic!("{o:?}"),
    }
    // UseRequestPage(false) before the Run: the setter reads the schema, so it is where main refuses.
    match &result("Run_X_Variable").outcome {
        Outcome::NotRun(why) => assert_eq!(
            why,
            "Report \"RX X\": report property inherentpermissions is not supported yet"
        ),
        o => panic!("{o:?}"),
    }
}

/// Restricted session: every use of a declaring report that is no start is refused with main's text (no pin or probe measured one
/// under a set); a start of one whose code reads its own schema is refused at the start.
#[test]
fn a_declaring_report_is_refused_for_every_use_that_is_no_start_in_a_restricted_session() {
    let page = "RX Request Page X";
    for (w, report) in [
        ("SetTableView", page),
        ("UseRequestPageGetter", page),
        ("UseRequestPageSetter", page),
        ("ObjectId", page),
        ("PrintVariable", page),
        ("PrintStatic", page),
        ("WordXmlPartVariable", page),
        ("WordXmlPartStatic", page),
        ("RunRequestPageStatic", page),
        ("RunRequestPageVariable", page),
        ("RunRequestPageQuit", "RX Quit X"),
        ("ProcObjectId", "RX Proc X"),
        ("ProcSetTableView", "RX Proc X"),
        ("ProcUseRequestPage", "RX Proc X"),
        ("RdlcLayoutVariable", page),
        ("LanguageVariable", page),
        ("FormatRegionVariable", page),
    ] {
        let text = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        let test = format!("{w}_Restricted");
        match &result(&test).outcome {
            // A restricted first use of a report with OnInitReport is refused at the admission, before OnInitReport, as every
            // start of such a report is (`report_admission`): the use is not known there, so the reason names the start.
            Outcome::NotRun(why) if test == "RunRequestPageQuit_Restricted" => assert!(
                why.starts_with("a start of report id 51631 RX Quit X that declares InherentPermissions"),
                "{test}: {why}"
            ),
            Outcome::NotRun(why) => assert_eq!(why, &text, "{test}"),
            o => panic!("{test}: {o:?}"),
        }
    }
    // A start whose report reads CurrReport.ObjectId in its OnPreReport (or in a reportextension's) is refused at the start, in either
    // session, not in the middle of its run.
    let text = "Report \"RX Curr X\": report property inherentpermissions is not supported yet";
    let ext = "Report \"RX Ext Curr X\": report property inherentpermissions is not supported yet";
    for test in [
        "CurrReportObjectId_Running",
        "CurrReportObjectId_Unrestricted",
        "ExtCurrReportObjectId_Restricted",
        "ExtCurrReportObjectId_Unrestricted",
    ] {
        let text = if test.starts_with("Ext") { ext } else { text };
        match &result(test).outcome {
            Outcome::NotRun(why) => assert_eq!(why, text, "{test}"),
            o => panic!("{test}: {o:?}"),
        }
        assert_eq!(result(test).assumptions.len(), 0, "{test}: nothing is assumed");
    }
}

/// The static layout readers and `GetSubstituteReportId` read no schema on main: they answer for a declaring report as for any, in a
/// restricted and an unrestricted session, with nothing refused and nothing assumed (corpus PR 2136 :3078-3148 measured them, but the
/// answer is main's whatever the cells say).
#[test]
fn the_static_layout_readers_and_the_substitute_id_answer_as_main_in_every_session() {
    for test in [
        "RdlcLayoutStatic_Restricted",
        "RdlcLayoutStatic_Unrestricted",
        "DefaultLayoutStatic_Restricted",
        "DefaultLayoutStatic_Unrestricted",
        "GetSubstituteReportId_Restricted",
        "GetSubstituteReportId_Unrestricted",
    ] {
        let r = result(test);
        match &r.outcome {
            // The test app holds no layout file: main's own refusals of the layout reader and of the cell's Option to Text
            // conversion, not the declaring report's.
            Outcome::NotRun(why) if test.starts_with("RdlcLayout") => {
                assert!(
                    why.starts_with("Report.RDLCLayout of a layout whose file"),
                    "{test}: {why}"
                )
            }
            Outcome::NotRun(why) if test.starts_with("DefaultLayout") => {
                assert_eq!(why, "conversion of Option member 'RDLC' to Text", "{test}")
            }
            Outcome::Pass if test.starts_with("GetSubstituteReportId") => {}
            o => panic!("{test}: {o:?}"),
        }
        assert!(
            r.assumptions.is_empty(),
            "{test}: nothing is assumed: {:?}",
            r.assumptions
        );
    }
}

/// An unrestricted static start of a declaring report with an OnInitReport (logging, or quitting) is the cell of corpus PR 2136
/// (FIL, FIQ: the report is served, under the assumption, also when its CurrReport.Quit returns before the gate); the same report
/// started on a variable, where the Quit is no cell, is refused before the trigger runs and assumes nothing.
#[test]
fn an_oninitreport_is_admitted_for_the_static_starts_and_a_quit_on_a_variable_is_refused_before_the_trigger() {
    for test in [
        "InitX_Run_Unr",
        "InitX_Execute_Unr",
        "InitQuitE_Run_Unr",
        "InitQuitE_Execute_Unr",
        "InitQuitB_Run_Unr",
        "InitQuitB_Execute_Unr",
    ] {
        served(test);
    }
    let r = result("InitQuitE_Variable_Unr");
    match &r.outcome {
        Outcome::NotRun(why) => assert_eq!(
            why,
            "Report \"RX Init Quit E\": report property inherententitlements is not supported yet"
        ),
        o => panic!("{o:?}"),
    }
    assert!(r.assumptions.is_empty(), "nothing is assumed");
}

/// The facts of a report that no cell of corpus PR 2136 measured are read by the gate, each one: the report's `Permissions`,
/// `UseTemporary`, `RequestFilterFields`, a nested data item without a link, a third data item, no data item, a local or a public
/// procedure, a caption column, a labels section, `DefaultLayout` with `RDLCLayout`, and `OnQueryClosePage`. Each is main's refusal,
/// before anything of the report runs, with no assumption.
#[test]
fn a_report_feature_without_a_cell_is_main_refusal_and_assumes_nothing() {
    let mut bad = Vec::new();
    for (test, report) in [
        ("Permissions_X_Unr", "RX Permissions X"),
        ("UseTemporary_X_Unr", "RX Use Temp X"),
        ("RequestFilterFields_X_Unr", "RX Req Filter X"),
        ("NestedWithoutLink_X_Unr", "RX Nested No Link X"),
        ("ThreeItems_X_Unr", "RX Three Items X"),
        ("NoDataItem_X_Unr", "RX No Item X"),
        ("LocalProcedure_X_Unr", "RX Local Proc X"),
        ("PublicProcedure_X_Unr", "RX Public Proc X"),
        ("CaptionColumn_X_Unr", "RX Caption Col X"),
        ("Labels_X_Unr", "RX Labels X"),
        ("DefaultLayout_X_Unr", "RX Default Layout X"),
        ("OnQueryClosePage_X_Unr", "RX Query Close X"),
        ("PinWithInit_X_Unr", "RX Pin Init X"),
    ] {
        let r = result(test);
        let refused = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        if r.outcome != Outcome::NotRun(refused) || !r.assumptions.is_empty() {
            bad.push(format!("{test}: {:?} {:?}", r.outcome, r.assumptions));
        }
    }
    assert!(bad.is_empty(), "{bad:#?}");
}

/// The features of the cells of round 6 (corpus PR 2136, ReportInherentTwins.al:9172-11030) are served for the starts of those cells and
/// refused for every other start: an RDLC report with DefaultLayout and RDLCLayout, labels, caption columns, a column and a nested temporary
/// item filled by local procedures, RequestFilterFields and Permissions for the static SaveAs to Xml (with a RecordRef for every letter); a
/// ProcessingOnly report with local procedures, Permissions and a request page for the static Run by id and false (P1), with a public
/// procedure for a variable (P2), with RequestFilterFields and item triggers (P4) or four sibling items (P5) for the static Run.
#[test]
fn the_features_of_round_6_are_served_for_the_starts_of_their_cells_only() {
    for test in [
        "R1_SaveXml_Unr",
        "R2_SaveXml_Unr",
        "R3_SaveXml_Unr",
        "R4_SaveXml_X_Unr",
        "R4_SaveXml_E_Unr",
        "R4_SaveXml_B_Unr",
        "R4_SaveXmlRef_E_Unr",
        "R4_SaveXmlRef_B_Unr",
        "P1_RunIdFalse_Unr",
        "P2_Variable_Unr",
        "P4_RunIdFalse_Unr",
        "P5_RunIdFalse_Unr",
    ] {
        served(test);
    }
    for (test, report) in [
        ("R4_Run_Static_Unr", "RX R4 X"),
        ("R4_SavePdf_Static_Unr", "RX R4 X"),
        ("P1_Variable_Unr", "RX P1 X"),
        ("P2_Static_Unr", "RX P2 X"),
    ] {
        let r = result(test);
        let refused = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        assert_eq!(r.outcome, Outcome::NotRun(refused), "{test}");
        assert!(r.assumptions.is_empty(), "{test}: nothing is assumed");
    }
}

/// The `Permissions` property is read as a list of grants: several tabledata grants, in any order and with any letters out of `rimd`, do
/// not decide the run (the cells' reports state one grant of rimd; the count is no shape). An object grant, an uppercase letter, a letter
/// out of `rimd` and an empty entry refuse with main's text and assume nothing.
#[test]
fn permissions_is_read_as_a_list_of_tabledata_grants() {
    for test in ["Grants_Several_Unr", "Grants_LettersOutOfOrder_Unr"] {
        served(test);
    }
    for (test, report) in [
        ("Grants_ObjectGrant_Unr", "RX Grants Obj X"),
        ("Grants_Uppercase_Unr", "RX Grants Up X"),
        ("Grants_OtherLetter_Unr", "RX Grants Let X"),
        ("Grants_EmptyEntry_Unr", "RX Grants Empty X"),
    ] {
        let r = result(test);
        let refused = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        assert_eq!(r.outcome, Outcome::NotRun(refused), "{test}");
        assert!(r.assumptions.is_empty(), "{test}: nothing is assumed");
    }
}

/// The whole reports of round 7 (corpus PR 2136, ReportInherentTwins.al:12359-13147): the batch job C1 (ProcessingOnly, a public setter,
/// local procedures, four grants, a request page with a Boolean field in a group, OnPreReport and OnPostReport) for the static Run by id
/// and false and for the variable start; the document report C2 (RDLC, no report-level trigger, grants as a list, RequestFilterFields
/// without UseRequestPage) for the static SaveAs to Xml, and S1 (a helper codeunit, the RecordRef made from a Variant, the result dropped
/// or used), every letter. Starts no cell made refuse: a dropped result without a RecordRef, a Run of the document report, a SaveAs of the
/// batch job; and a dropped result under an exact permission set (S1_Exec and S1_NoExec isolate nothing) stays refused.
#[test]
fn the_whole_reports_of_round_7_are_served_for_the_starts_of_their_cells_only() {
    for test in [
        "C1_RunIdFalse_X_Unr",
        "C1_RunIdFalse_E_Unr",
        "C1_RunIdFalse_B_Unr",
        "C1_Variable_X_Unr",
        "C2_SaveXml_X_Unr",
        "C2_SaveXml_E_Unr",
        "C2_SaveXml_B_Unr",
        "S1_Dropped_HelperRef_X_Unr",
        "S1_Dropped_HelperRef_E_Unr",
        "S1_Used_HelperRef_B_Unr",
    ] {
        served(test);
    }
    for (test, report) in [
        ("S1_Dropped_NoRef_Unr", "RX C2 X"),
        ("C1_SaveXml_X_Unr", "RX C1 X"),
        ("C2_Run_Static_X_Unr", "RX C2 X"),
    ] {
        let r = result(test);
        let refused = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        assert_eq!(r.outcome, Outcome::NotRun(refused), "{test}");
        assert!(r.assumptions.is_empty(), "{test}: nothing is assumed");
    }
    let lowered = result("S1_Dropped_HelperRef_Lowered");
    assert!(
        matches!(lowered.outcome, Outcome::NotRun(_)),
        "a dropped result under an exact set: {:?}",
        lowered.outcome
    );
}

/// A variable start of a declaring report is admitted before its OnInitReport runs, with the same gate and the same mark as a static
/// start: a trigger that fails still leaves the assumption in the result (the test is flagged, not clean), and a logging one is served.
#[test]
fn a_variable_start_is_admitted_and_marked_before_its_oninitreport_runs() {
    served("InitLog_Variable_Unr");
    let r = result("InitErr_Variable_Unr");
    match &r.outcome {
        Outcome::Fail(m) => assert!(m.contains("init boom"), "{m}"),
        o => panic!("{o:?}"),
    }
    assert!(
        r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{:?}",
        r.assumptions
    );
}

/// An unrestricted start is served only when every feature of the report has a cell (`report_features`): a report with
/// OnPostReport and data item triggers is served, one with OnPreRendering or a MaxIteration is main's refusal.
#[test]
fn an_unrestricted_start_is_served_only_for_the_features_a_cell_measured() {
    served("PostReport_X_Unr");
    served("ItemTriggers_X_Unr");
    for (test, report) in [
        ("PreRendering_X_Unr", "RX Pre Rendering X"),
        ("MaxIteration_X_Unr", "RX Max Iteration X"),
    ] {
        let r = result(test);
        match &r.outcome {
            Outcome::NotRun(why) => assert_eq!(
                why,
                &format!("Report \"{report}\": report property inherentpermissions is not supported yet"),
                "{test}"
            ),
            o => panic!("{test}: {o:?}"),
        }
        assert!(r.assumptions.is_empty(), "{test}: nothing is assumed");
    }
}

/// Execute with parameters that are no request page's XML, and Execute of a variable with plain text, are no cell: refused as main
/// refuses. A static Execute with a RecordRef, with or without the XML parameters, is measured (H3, :7478-:7588) and served.
#[test]
fn an_unrestricted_execute_serves_the_measured_argument_forms_and_refuses_the_rest() {
    for test in ["ExecuteRecRef_X_Unr", "ExecuteParamsRecRef_X_Unr"] {
        served(test);
    }
    for test in ["ExecutePlainText_X_Unr", "ExecuteVarPlainText_X_Unr"] {
        let r = result(test);
        match &r.outcome {
            Outcome::NotRun(why) => assert_eq!(
                why, "Report \"RX X\": report property inherentpermissions is not supported yet",
                "{test}"
            ),
            o => panic!("{test}: {o:?}"),
        }
        assert!(r.assumptions.is_empty(), "{test}: nothing is assumed");
    }
}

/// Unrestricted session: the calls corpus PR 2136 measured on a declaring report and on its twin (every cell equal) go on under the
/// assumption; every other call keeps main's refusal.
#[test]
fn an_unrestricted_session_serves_the_twin_cells_and_refuses_the_rest() {
    let page = "RX Request Page X";
    let refused = |test: &str, report: &str| {
        let text = format!("Report \"{report}\": report property inherentpermissions is not supported yet");
        match &result(test).outcome {
            Outcome::NotRun(why) => assert_eq!(why, &text, "{test}"),
            o => panic!("{test}: {o:?}"),
        }
        assert!(result(test).assumptions.is_empty(), "{test}: nothing is assumed");
    };
    // Served: Pass under the assumption.
    for test in [
        "SetTableView_Unrestricted",
        "UseRequestPageGetter_Unrestricted",
        "UseRequestPageSetter_Unrestricted",
        "ObjectId_Unrestricted",
        "WordXmlPartVariable_Unrestricted",
        "WordXmlPartStatic_Unrestricted",
        "Run_X_Unr",
        "RunModal_X_Unr",
        "SaveAsXml_X_Unr",
        "Run_E_Unr",
        "Execute_X_Unr",
        "Run_B_Unr",
        "Run_X_WindowArg_Unr",
        // The argument cells of corpus PR 2136 (:3953-4253).
        "RunIdFalse_X_Unr",
        "RunIdFalseFalse_X_Unr",
        "RunIdFalseFalseRec_X_Unr",
        "RunModalIdFalse_X_Unr",
        "RunIdFalse_E_Unr",
        "RunIdFalseFalseRec_B_Unr",
        "RunIdFalseFalseRec_E_Unr",
        "ExecuteParams_X_Unr",
        "ExecuteVarParams_X_Unr",
        "SaveAsPdfParams_X_Unr",
        "SaveAsXmlRecRef_X_Unr",
        "DefaultLayoutVar_X_Unr",
        "ViewChainRun_E_Unr",
        "ViewChainRunModal_B_Unr",
    ] {
        served(test);
    }
    // Served, and then the test has no handler for the request page it opens (as the twin's call would not have either).
    for test in [
        "RunRequestPageStatic_Unrestricted",
        "RunRequestPageVariable_Unrestricted",
    ] {
        match &result(test).outcome {
            Outcome::Fail(why) => assert!(why.starts_with("Unhandled UI: RequestPage"), "{test}: {why}"),
            o => panic!("{test}: {o:?}"),
        }
        assert!(
            result(test)
                .assumptions
                .contains(&Assumption::ReportInherentPermissionsExecute),
            "{test}"
        );
    }
    // Refused: a call no cell measured (a Print, a procedure of the report called on a variable, a Run with a window argument, a
    // processing-only report, a dropped SaveAs result, a property text no cell has).
    for test in ["PrintVariable_Unrestricted", "PrintStatic_Unrestricted"] {
        refused(test, page);
    }
    for test in [
        "ProcObjectId_Unrestricted",
        "ProcSetTableView_Unrestricted",
        "ProcUseRequestPage_Unrestricted",
    ] {
        refused(test, "RX Proc X");
    }
    // ProcessingOnly reports (:4747-5138): served for every letter.
    for test in [
        "PinRunIdFalse_X_Unr",
        "PinRunModalIdFalse_X_Unr",
        "PinRunIdFalse_E_Unr",
        "PinRunModalIdFalse_B_Unr",
        "PoExecuteParams_X_Unr",
        "PoExecuteParams_E_Unr",
        "PoExecuteParams_B_Unr",
        "PoRunIdFalse_X_Unr",
        "PoRunIdFalseFalseRec_E_Unr",
        "PoViewChainRun_X_Unr",
        "PoViewChainRunModal_B_Unr",
        "PoRequestPageOk_X_Unr",
        "PoRunModalRequestPageCancel_E_Unr",
    ] {
        served(test);
    }
    // ProcessingOnly, not measured: Execute without parameters, Execute on a variable, SaveAs, a variable Run that shows its page,
    // the id alone for a report without a request page, a request page closed by Preview.
    refused("PoExecuteEmpty_X_Unr", "RX PO X");
    refused("PoExecuteVarParams_X_Unr", "RX PO X");
    refused("PoSaveAsXml_X_Unr", "RX PO X");
    refused("PoVarRunPageShown_X_Unr", "RX PO X");
    match &result("PinRunBare_E_Unr").outcome {
        Outcome::NotRun(why) => assert_eq!(
            why,
            "Report \"RX Pin E\": report property inherententitlements is not supported yet"
        ),
        o => panic!("PinRunBare_E_Unr: {o:?}"),
    }
    // A request page not closed by OK or Cancel (Preview, a handler that only returns; TestRequestPage has no Close): the start was
    // admitted, and the end of the handler refuses as main (nothing ran after it).
    for (test, report, property) in [
        ("PoRequestPagePreview_B_Unr", "RX PO B", "inherentpermissions"),
        ("PoHandlerReturns_X_Unr", "RX PO X", "inherentpermissions"),
    ] {
        match &result(test).outcome {
            Outcome::NotRun(why) => assert_eq!(
                why,
                &format!("Report \"{report}\": report property {property} is not supported yet"),
                "{test}"
            ),
            o => panic!("{test}: {o:?}"),
        }
    }
    // :4243 passes the declaring gate; the runner's own refusal of a RecordRef next to parameters (a view it does not pin) answers.
    match &result("SaveAsXmlParamsRecRef_X_Unr").outcome {
        Outcome::NotRun(why) => assert!(why.starts_with("a RecordRef with a view other than"), "{why}"),
        o => panic!("SaveAsXmlParamsRecRef_X_Unr: {o:?}"),
    }
    // Not in the argument cells: a request page shown, SystemPrinter true, Execute of a variable without parameters, Print,
    // Execute with parameters for InherentEntitlements = X alone.
    refused("RunIdTrue_X_Unr", "RX X");
    refused("RunSystemPrinterTrue_X_Unr", "RX X");
    refused("ExecuteVarEmpty_X_Unr", "RX X");
    refused("PrintParams_X_Unr", "RX X");
    // Execute was measured for InherentPermissions = X alone: the other letters are refused.
    refused("Execute_B_Unr", "RX X Ent X");
    match &result("Execute_E_Unr").outcome {
        Outcome::NotRun(why) => assert_eq!(
            why,
            "Report \"RX Entitlements\": report property inherententitlements is not supported yet"
        ),
        o => panic!("Execute_E_Unr: {o:?}"),
    }
    refused("Run_ProcessingOnly_Unr", "RX Processing Only X");
    refused("SaveAs_ResultDropped_Unr", "RX X");
    refused("Run_LowerX_Unr", "RX Lower X");
}

/// The report body is part of the measured cell: an OnPreReport that is not the probe's log insert is not served.
#[test]
fn a_report_whose_body_differs_from_the_probes_is_not_served() {
    refused_granted("OtherBody_X_Granted");
    // The columns, the log record's table and the data item's table are compared with the probe's, not only the trigger's statements.
    refused_granted("ColumnCall_X_Granted");
    refused_granted("LogOtherTable_X_Granted");
    refused_granted("RowOtherTable_X_Granted");
}

#[test]
fn run_runmodal_and_saveas_of_the_measured_shape_run_under_the_assumption() {
    served("Run_X");
    served("RunModal_X");
    served("SaveAs_X");
}

#[test]
fn a_set_that_grants_execute_runs_the_report_under_the_assumption() {
    let r = result("Run_X_ExecuteGranted");
    assert_eq!(r.outcome, Outcome::Pass);
    assert!(
        r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{:?}",
        r.assumptions
    );
}

#[test]
fn a_report_without_the_property_or_with_entitlements_alone_raises_the_denial() {
    for (test, report) in [
        ("Run_Plain_Denied", "51610 RX Plain"),
        ("Run_Entitlements_Denied", "51612 RX Entitlements"),
    ] {
        let r = result(test);
        match &r.outcome {
            Outcome::Fail(m) => assert!(
                m.contains(&format!("(Report {report} Execute:")) && m.ends_with("|DB:ExecuteObjDenied"),
                "{test}: {m}"
            ),
            o => panic!("{test}: {o:?}"),
        }
        // A report without the property is main's; with entitlements alone the denial is served under the entry (ae_ cells).
        assert_eq!(
            r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
            test == "Run_Entitlements_Denied",
            "{test}: {:?}",
            r.assumptions
        );
    }
}

#[test]
fn every_other_start_of_a_report_with_the_property_is_refused() {
    for test in [
        "Run_X_TwoSets",
        "Run_X_RequestWindow",
        "Execute_X",
        "Run_X_ProcessingOnly",
        "Run_X_RequestPage",
        "SaveAs_X_ResultDropped",
        "SaveAs_X_Variable",
        "Run_X_LowerCase",
        "Run_RX",
        "Run_R",
        "SaveAs_Bare_ResultDropped",
        "SaveAs_Bare_Variable",
        "SaveAs_Bare_Html",
        "Run_X_EmptyDataset",
        "Run_X_WithReportExtension",
        // Round 4: the shapes the probe's reports do not have, and a start of the same report that the served ones leave out.
        "Run_InitReport_X",
        "RunModal_InitReport_X",
        "SaveAs_InitReport_X",
        "SaveAs_EntBare",
        "SaveAs_EntBare_Dropped",
        "SaveAs_EntBare_Variable",
        "Run_EntBare",
        "RunModal_EntBare",
        "Run_X_EntLower",
        "Run_X_EntR",
        "SaveAs_X_EntLower",
        "Run_PostReport_X",
        "Run_ItemTrigger_X",
        "Run_Ent_TwoSets",
        "RunModal_Ent_TwoSets",
        "SaveAs_Ent_TwoSets",
    ] {
        refused(test);
    }
    // Under a set that grants Execute only the starts group C measured are served (Run, RunModal, Xml SaveAs with the result used).
    for test in ["Execute_X_ExecuteGranted", "Run_X_RequestWindow_ExecuteGranted"] {
        refused_granted(test);
    }
}

#[test]
fn both_properties_with_x_are_served_and_entitlements_alone_keeps_the_denial_and_the_false_under_the_assumption() {
    served("Run_X_EntX");
    served("SaveAs_X_EntX");
    let r = result("SaveAs_Entitlements_False");
    assert_eq!(r.outcome, Outcome::Pass);
    assert!(r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute));
    match &result("RunModal_Entitlements_Denied").outcome {
        Outcome::Fail(m) => assert!(m.ends_with("|DB:ExecuteObjDenied"), "{m}"),
        o => panic!("{o:?}"),
    }
}

/// A start after a SubstituteReport that selected another report keeps main's answer (not served in this PR; corpus PR 2136 measured
/// Run, RunModal and Execute for a follow-up): a report that declares either property is refused with the reason main gives for its
/// schema, whichever start, under a lowered session or not. A SaveAs resolves the original first, so it is refused for the original too.
const SUBSTITUTED: &str = r#"
table 51600 "RX Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
permissionset 51603 "RX D" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, codeunit * = X; }
report 51661 "RX S OrigA"
{
    UseRequestPage = false; DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51662 "RX S OrigB"
{
    UseRequestPage = false; DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51663 "RX S OrigC"
{
    UseRequestPage = false; DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51664 "RX S OrigX"
{
    UseRequestPage = false; DefaultRenderingLayout = L; InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51665 "RX S ReplX"
{
    UseRequestPage = false; DefaultRenderingLayout = L; InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() begin end;
}
report 51666 "RX S ReplEnt"
{
    UseRequestPage = false; DefaultRenderingLayout = L; InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() begin end;
}
report 51667 "RX S ReplNoInit"
{
    UseRequestPage = false; DefaultRenderingLayout = L; InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51670 "RX S OrigF"
{
    UseRequestPage = false; DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
report 51671 "RX S ReplBoth"
{
    UseRequestPage = false; DefaultRenderingLayout = L; InherentEntitlements = X; InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
codeunit 51672 "RX S Printers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure OnSetup(var Printers: Dictionary of [Text[250], JsonObject])
    begin
        Error('printers boom');
    end;
}
report 51668 "RX S ReplPlain"
{
    UseRequestPage = false; DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}
codeunit 51669 "RX S Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        case ReportId of
            51661: NewReportId := 51665;
            51662: NewReportId := 51666;
            51663: NewReportId := 51667;
            51664: NewReportId := 51668;
            51670: NewReportId := 51671;
        end;
    end;
}
codeunit 51620 "RX Cell"
{
    var
        Mock: Codeunit "Permissions Mock";
    procedure Start(Id: Integer; Mode: Integer)
    var
        Seeded: Record "RX Row";
        Row: Record "RX Row" temporary;
        OutS: OutStream;
        Result: Boolean;
        Answer: Text;
    begin
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Mock.Start();
        Mock.SetExactPermissionSet('RX D');
        case Mode of
            1: Report.Run(Id);
            2: Report.RunModal(Id);
            3: Report.Execute(Id, '');
            4: Result := Report.SaveAs(Id, '', ReportFormat::Xml, OutS);
            5: Answer := Report.RunRequestPage(Id);
        end;
    end;
}
"#;

/// (cell, the report main names when it refuses): A, B, C replaced by a declaring report, and the declaring original X by a plain one.
const SUBSTITUTED_CELLS: &[(&str, u32, u32, &str, &str)] = &[
    ("A", 51661, 1, "RX S ReplX", "inherentpermissions"),
    ("A", 51661, 2, "RX S ReplX", "inherentpermissions"),
    ("A", 51661, 3, "RX S ReplX", "inherentpermissions"),
    ("A", 51661, 4, "RX S ReplX", "inherentpermissions"),
    ("B", 51662, 1, "RX S ReplEnt", "inherententitlements"),
    ("B", 51662, 3, "RX S ReplEnt", "inherententitlements"),
    ("B", 51662, 4, "RX S ReplEnt", "inherententitlements"),
    ("C", 51663, 1, "RX S ReplNoInit", "inherentpermissions"),
    ("C", 51663, 2, "RX S ReplNoInit", "inherentpermissions"),
    ("C", 51663, 3, "RX S ReplNoInit", "inherentpermissions"),
    ("C", 51663, 4, "RX S ReplNoInit", "inherentpermissions"),
    ("X", 51664, 4, "RX S OrigX", "inherentpermissions"),
    ("F", 51670, 1, "RX S ReplBoth", "inherententitlements"),
    ("F", 51670, 4, "RX S ReplBoth", "inherententitlements"),
];

/// RunRequestPage raises SetupPrinters before the replacement is looked up, and an error of a subscriber there comes out first, as on main.
const PRINTERS_CELLS: &[(&str, u32)] = &[("A", 51661), ("B", 51662), ("C", 51663), ("F", 51670)];

#[test]
fn a_start_after_a_substitution_keeps_main_s_answer_for_a_declaring_report() {
    let mut app = SUBSTITUTED.to_string();
    for (n, (cell, id, mode, _, _)) in SUBSTITUTED_CELLS.iter().enumerate() {
        app += &format!(
            "codeunit {} \"RX T{n}\" {{ Subtype = Test; TestPermissions = Disabled; [Test] procedure Cell_{cell}_{mode}() var Cell: Codeunit \"RX Cell\"; begin Cell.Start({id}, {mode}); end; }}\n",
            51700 + n
        );
    }
    for (n, (cell, id)) in PRINTERS_CELLS.iter().enumerate() {
        app += &format!(
            "codeunit {} \"RX P{n}\" {{ Subtype = Test; TestPermissions = Disabled; [Test] procedure Printers_{cell}() var Cell: Codeunit \"RX Cell\"; begin Cell.Start({id}, 5); end; }}\n",
            51800 + n
        );
    }
    let rt = run_app(&app);
    for (n, (cell, _)) in PRINTERS_CELLS.iter().enumerate() {
        let test = format!("Printers_{cell}");
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == test && r.codeunit == 51800 + n as u32)
            .expect("ran");
        match &r.outcome {
            Outcome::Fail(msg) => assert!(msg.contains("printers boom"), "{test}: {msg}"),
            o => panic!("{test}: {o:?}"),
        }
    }
    for (n, (cell, _, mode, name, property)) in SUBSTITUTED_CELLS.iter().enumerate() {
        let test = format!("Cell_{cell}_{mode}");
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == test && r.codeunit == 51700 + n as u32)
            .expect("ran");
        match &r.outcome {
            Outcome::NotRun(why) => {
                assert_eq!(
                    why,
                    &format!("Report \"{name}\": report property {property} is not supported yet"),
                    "{test}"
                )
            }
            o => panic!("{test}: {o:?}"),
        }
    }
}

const SUBSCRIBER: &str = r#"
table 51600 "RX Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
table 51601 "RX Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
permissionset 51603 "RX D" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD, codeunit * = X; }
permissionset 51604 "RX F" { Assignable = true; IncludedPermissionSets = "RX No Such Set"; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD, codeunit * = X; }
permissionset 51605 "RX G" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD, codeunit * = X, report * = X; }
report 51611 "RX X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'X'; Log.Insert(); end;
}
report 51612 "RX Entitlements"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'Ent'; Log.Insert(); end;
}
report 51616 "RX Both"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'Both'; Log.Insert(); end;
}
report 51617 "RX InitQuit"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Record "RX Log"; begin Log.Name := 'init'; Log.Insert(); CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}
codeunit 51666 "RX Flag"
{
    SingleInstance = true;
    var On: Boolean;
    procedure SetQuit(Value: Boolean) begin On := Value; end;
    procedure QuitNow(): Boolean begin exit(On); end;
}
report 51618 "RX SelfQuit"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    procedure Touch() begin end;
    procedure Again() begin Report.Run(Report::"RX SelfQuit"); end;
    trigger OnInitReport() var Log: Record "RX Log"; Flag: Codeunit "RX Flag"; begin Log.Name := 'init'; if Log.Insert() then; if Flag.QuitNow() then CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}
report 51619 "RX SelfLog"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { } }
    procedure Touch() begin end;
    procedure Again() begin Report.Run(Report::"RX SelfLog"); end;
    trigger OnInitReport() var Log: Record "RX Log"; begin Log.Name := 'init'; if Log.Insert() then; end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}
report 51621 "RX SelfTrig"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() begin Report.Run(Report::"RX SelfTrig"); end;
}
report 51622 "RX SelfViaHelper"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Back: Codeunit "RX SelfHelper"; begin Back.Go(1); end;
}
report 51623 "RX SelfProcHelper"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { } }
    procedure ViaHelper() var Back: Codeunit "RX SelfHelper"; begin Back.Go(2); end;
}
codeunit 51680 "RX SelfHelper"
{
    procedure Go(Which: Integer)
    begin
        case Which of
            1:
                Report.Run(Report::"RX SelfViaHelper");
            2:
                Report.Run(Report::"RX SelfProcHelper");
        end;
    end;
}
report 51620 "RX SelfPlain"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { } }
    procedure Touch() begin end;
    procedure Again() begin Report.Run(Report::"RX SelfPlain"); end;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'pre'; Log.Insert(); end;
}
codeunit 51663 "RX Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnGo(Which: Integer) begin end;
}
codeunit 51665 "RX Helper"
{
    procedure Start(Which: Integer; var OutS: OutStream)
    var Result: Boolean;
    begin
        case Which of
            11:
                Report.Run(Report::"RX X");
            23:
                Result := Report.SaveAs(Report::"RX Entitlements", '', ReportFormat::Xml, OutS);
        end;
    end;
}
codeunit 51664 "RX Sub"
{
    var OutS: OutStream; Row: Record "RX Row" temporary; Helper: Codeunit "RX Helper";
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RX Pub", 'OnGo', '', false, false)]
    local procedure Go(Which: Integer)
    var Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        if Which >= 100 then begin
            Helper.Start(Which - 100, OutS);
            exit;
        end;
        case Which of
            41:
                Report.Run(Report::"RX InitQuit");
            42:
                Report.RunModal(Report::"RX InitQuit");
            11:
                Report.Run(Report::"RX X");
            12:
                Report.RunModal(Report::"RX X");
            13:
                Result := Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
            21:
                Report.Run(Report::"RX Entitlements");
            22:
                Report.RunModal(Report::"RX Entitlements");
            23:
                Result := Report.SaveAs(Report::"RX Entitlements", '', ReportFormat::Xml, OutS);
            31:
                Report.Run(Report::"RX Both");
            32:
                Report.RunModal(Report::"RX Both");
            33:
                Result := Report.SaveAs(Report::"RX Both", '', ReportFormat::Xml, OutS);
        end;
    end;
}
codeunit 51620 "RX Cell"
{
    var Mock: Codeunit "Permissions Mock"; Pub: Codeunit "RX Pub"; SelfQuit: Report "RX SelfQuit"; SelfLog: Report "RX SelfLog"; SelfPlain: Report "RX SelfPlain"; ViaProc: Report "RX SelfProcHelper";
    procedure Unlowered(Which: Integer)
    var Seeded: Record "RX Row";
    begin
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        case Which of
            1:
                SelfPlain.Again();
            2:
                Report.Run(Report::"RX X");
            3:
                Report.Run(Report::"RX SelfTrig");
            4:
                Report.Run(Report::"RX SelfViaHelper");
            5:
                ViaProc.ViaHelper();
        end;
    end;

    procedure Lowered(Role: Code[20]; Which: Integer)
    var Seeded: Record "RX Row"; Flag: Codeunit "RX Flag";
    begin
        if (Which = 107) or (Which = 108) then begin
            SelfLog.Touch();
            Flag.SetQuit(true);
        end;
        // The variable is made before the set is lowered.
        if (Which >= 109) and (Which <= 112) then
            SelfPlain.Touch();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Mock.Start();
        Mock.SetExactPermissionSet(Role);
        if Which >= 200 then
            Pub.OnGo(Which - 100)
        else if Which >= 100 then
            Direct(Which)
        else
            Pub.OnGo(Which);
    end;

    local procedure Direct(Which: Integer)
    var
        OutS: OutStream;
        Row: Record "RX Row" temporary;
        Result: Boolean;
        Fresh: Report "RX SelfPlain";
        Answer: Text;
    begin
        Row.Data.CreateOutStream(OutS);
        case Which of
            109:
                Answer := SelfPlain.ObjectId(false);
            110:
                Answer := Fresh.ObjectId(false);
            111:
                SelfPlain.Run();
            112:
                Fresh.Run();
            101:
                Report.Run(Report::"RX Entitlements");
            102:
                Result := Report.SaveAs(Report::"RX Entitlements", '', ReportFormat::Xml, OutS);
            103:
                Report.Run(Report::"RX X");
            104:
                Result := Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
            107:
                SelfQuit.Again();
            108:
                SelfLog.Again();
            105:
                Report.Run(Report::"RX InitQuit");
            106:
                Report.RunModal(Report::"RX InitQuit");
        end;
    end;
}
codeunit 51700 "RX S00" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_X_Run() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 11); end; }
codeunit 51701 "RX S01" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_X_Modal() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 12); end; }
codeunit 51702 "RX S02" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_X_Save() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 13); end; }
codeunit 51703 "RX S03" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Ent_Run() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 21); end; }
codeunit 51704 "RX S04" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Ent_Modal() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 22); end; }
codeunit 51705 "RX S05" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Ent_Save() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 23); end; }
codeunit 51706 "RX S06" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Both_Run() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 31); end; }
codeunit 51707 "RX S07" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Both_Modal() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 32); end; }
codeunit 51708 "RX S08" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Both_Save() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 33); end; }
codeunit 51709 "RX S09" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Ent_Save_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 23); end; }
codeunit 51710 "RX S10" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_X_Run_Granted() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX G', 11); end; }
codeunit 51720 "RX S20" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_Ent_Run_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 101); end; }
codeunit 51721 "RX S21" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_Ent_Save_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 102); end; }
codeunit 51722 "RX S22" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_X_Run_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 103); end; }
codeunit 51723 "RX S23" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_X_Save_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 104); end; }
codeunit 51730 "RX S30" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_X_Run_ViaHelper() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 211); end; }
codeunit 51731 "RX S31" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_Ent_Save_ViaHelper() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 223); end; }
codeunit 51740 "RX S40" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_InitQuit_Run() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 41); end; }
codeunit 51741 "RX S41" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Sub_InitQuit_Modal() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 42); end; }
codeunit 51742 "RX S42" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_InitQuit_Run() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 105); end; }
codeunit 51743 "RX S43" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_InitQuit_Modal() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 106); end; }
codeunit 51750 "RX S50" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Self_Quit_Complete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 107); end; }
codeunit 51751 "RX S51" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Self_Log_Complete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 108); end; }
codeunit 51752 "RX S52" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Self_Quit_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 107); end; }
codeunit 51761 "RX S61" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Trigger_Via_Helper_Unlowered() var Cell: Codeunit "RX Cell"; begin Cell.Unlowered(4); end; }
codeunit 51762 "RX S62" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Proc_Via_Helper_Unlowered() var Cell: Codeunit "RX Cell"; begin Cell.Unlowered(5); end; }
codeunit 51760 "RX S60" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Trigger_Self_Start_Unlowered() var Cell: Codeunit "RX Cell"; begin Cell.Unlowered(3); end; }
codeunit 51754 "RX S54" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Self_Start_Unlowered() var Cell: Codeunit "RX Cell"; begin Cell.Unlowered(1); end; }
codeunit 51755 "RX S55" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Direct_Start_Unlowered() var Cell: Codeunit "RX Cell"; begin Cell.Unlowered(2); end; }
codeunit 51756 "RX S56" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Retained_ObjectId_Lowered() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 109); end; }
codeunit 51757 "RX S57" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Fresh_ObjectId_Lowered() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 110); end; }
codeunit 51758 "RX S58" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Retained_Run_Lowered() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 111); end; }
codeunit 51759 "RX S59" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Fresh_Run_Lowered() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX D', 112); end; }
codeunit 51753 "RX S53" { Subtype = Test; TestPermissions = Disabled; [Test] procedure Self_Log_Incomplete() var Cell: Codeunit "RX Cell"; begin Cell.Lowered('RX F', 108); end; }
"#;

/// A declaring report variable made before the lowering meets the same gate as a fresh one at the same lowered set (the state of the
/// session decides, not the moment the variable was made).
#[test]
fn a_retained_variable_is_classified_as_a_fresh_one() {
    let rt = run_app(SUBSCRIBER);
    let get = |name: &str| rt.results().iter().find(|r| r.test == name).expect("ran");
    for (retained, fresh) in [
        ("Retained_ObjectId_Lowered", "Fresh_ObjectId_Lowered"),
        ("Retained_Run_Lowered", "Fresh_Run_Lowered"),
    ] {
        let (a, b) = (get(retained), get(fresh));
        assert!(matches!(a.outcome, Outcome::NotRun(_)), "{retained}: {:?}", a.outcome);
        assert_eq!(a.outcome, b.outcome, "{retained} against {fresh}");
        assert_eq!(a.assumptions, b.assumptions, "{retained} against {fresh}");
    }
}

/// A start by the report's own code is refused in an unlowered session too, and a start from test code is the twin cell (Run, served
/// under the assumption).
#[test]
fn an_own_start_is_refused_in_an_unlowered_session() {
    let rt = run_app(SUBSCRIBER);
    let get = |name: &str| rt.results().iter().find(|r| r.test == name).expect("ran");
    // A start by a procedure of the report's own variable, and by one of its triggers, is the own-code start.
    match &get("Self_Start_Unlowered").outcome {
        Outcome::NotRun(why) => assert!(
            why.starts_with("a start of report id 51620 RX SelfPlain that declares InherentPermissions")
                && why.contains("made by the report's own code"),
            "{why}"
        ),
        o => panic!("{o:?}"),
    }
    match &get("Trigger_Self_Start_Unlowered").outcome {
        Outcome::NotRun(why) => assert!(
            why.starts_with("a start of report id 51621 RX SelfTrig that declares InherentPermissions")
                && why.contains("made by the report's own code"),
            "{why}"
        ),
        o => panic!("{o:?}"),
    }
    // Through a helper codeunit the report's own code is still on the stack.
    for (test, id, name) in [
        ("Trigger_Via_Helper_Unlowered", 51622, "RX SelfViaHelper"),
        ("Proc_Via_Helper_Unlowered", 51623, "RX SelfProcHelper"),
    ] {
        match &get(test).outcome {
            Outcome::NotRun(why) => assert!(
                why.starts_with(&format!(
                    "a start of report id {id} {name} that declares InherentPermissions"
                )) && why.contains("made by the report's own code"),
                "{test}: {why}"
            ),
            o => panic!("{test}: {o:?}"),
        }
    }
    let direct = get("Direct_Start_Unlowered");
    assert_eq!(direct.outcome, Outcome::Pass);
    assert!(
        direct
            .assumptions
            .contains(&Assumption::ReportInherentPermissionsExecute)
    );
}

/// Every start of a report that declares either property, called from an event subscriber, is refused: the probe measured direct
/// starts only, and the routine check skips a subscriber's calls, so OnPreReport would run. Whatever the verdict (the set denies
/// Execute, is not fully composed, or grants Execute).
#[test]
fn a_start_of_a_report_with_a_property_called_from_a_subscriber_is_refused() {
    let rt = run_app(SUBSCRIBER);
    let cells: &[(&str, usize)] = &[
        ("Self_Quit_Complete", 51618),
        ("Self_Log_Complete", 51619),
        ("Self_Quit_Incomplete", 51618),
        ("Self_Log_Incomplete", 51619),
        ("Sub_InitQuit_Run", 51617),
        ("Sub_InitQuit_Modal", 51617),
        ("Direct_InitQuit_Run", 51617),
        ("Direct_InitQuit_Modal", 51617),
        ("Sub_X_Run_ViaHelper", 51611),
        ("Sub_Ent_Save_ViaHelper", 51612),
        ("Direct_Ent_Run_Incomplete", 51612),
        ("Direct_Ent_Save_Incomplete", 51612),
        ("Direct_X_Run_Incomplete", 51611),
        ("Direct_X_Save_Incomplete", 51611),
        ("Sub_X_Run", 51611),
        ("Sub_X_Modal", 51611),
        ("Sub_X_Save", 51611),
        ("Sub_Ent_Run", 51612),
        ("Sub_Ent_Modal", 51612),
        ("Sub_Ent_Save", 51612),
        ("Sub_Both_Run", 51616),
        ("Sub_Both_Modal", 51616),
        ("Sub_Both_Save", 51616),
        ("Sub_Ent_Save_Incomplete", 51612),
        ("Sub_X_Run_Granted", 51611),
    ];
    for (name, id) in cells {
        let r = rt.results().iter().find(|r| r.test == *name).expect("ran");
        match &r.outcome {
            Outcome::NotRun(why) => assert!(why.contains(&format!("id {id}")), "{name}: {why}"),
            o => panic!("{name}: {o:?}"),
        }
    }
}
