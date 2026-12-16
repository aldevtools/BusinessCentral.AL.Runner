// The probe shapes of corpus PR 2075 (permissions/report-inherent/ReportInherentExecute.al): four reports with a dataset and an
// RDLC layout (no property, InherentPermissions = X, InherentEntitlements = X, both), run under permission sets that grant no
// Execute (RIP A) and Execute on reports and codeunits (RIP C). The probe's reports are one per entry point; here one report
// serves the three entry points, because the runner does not load an object once per session.
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50830 "RIP Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50831 "RIP Log"
{
    fields { field(1; Name; Text[50]) { } }
    keys { key(PK; Name) { Clustered = true; } }
}

// Group A of the probe: table data of the probe tables and nothing else.
permissionset 50840 "RIP A"
{
    Assignable = true;
    Permissions = tabledata "RIP Row" = RIMD, tabledata "RIP Log" = RIMD;
}

// A second set without Execute.
permissionset 50841 "RIP A2"
{
    Assignable = true;
    Permissions = tabledata "RIP Row" = R;
}

// Group C of the probe: Execute on reports and codeunits besides the table data.
permissionset 50842 "RIP C"
{
    Assignable = true;
    Permissions = tabledata "RIP Row" = RIMD, tabledata "RIP Log" = RIMD, report * = X, codeunit * = X;
}

// A stand-in for the set Permissions Mock.Set assigns first: Execute on every object kind.
permissionset 50843 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}

codeunit 50846 "RIP Lower"
{
    var
        H: DotNet PermissionTestHelper;

    procedure SetExact(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet(Role);
    end;

    procedure SetTwo(Role: Code[20]; Other: Code[20])
    begin
        SetExact(Role);
        H.AddEffectivePermissionSet(Other);
    end;

    procedure Restore()
    begin
        H.Clear();
    end;
}

report 50820 "RIP AN"
{
    // No property.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP AN';
        Log.Insert();
    end;
}

report 50821 "RIP AP"
{
    // InherentPermissions = X.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP AP';
        Log.Insert();
    end;
}

report 50822 "RIP AE"
{
    // InherentEntitlements = X alone.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP AE';
        Log.Insert();
    end;
}

report 50823 "RIP AB"
{
    // Both properties.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP AB';
        Log.Insert();
    end;
}

// A processing-only report, with and without the property.
report 50824 "RIP PN"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PN';
        Log.Insert();
    end;
}

report 50852 "RIP PR"
{
    // ProcessingOnly with a request page: InherentPermissions = X.
    ProcessingOnly = true;
    InherentPermissions = X;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ReqText; ReqText) { ApplicationArea = All; }
            }
        }
    }

    var
        ReqText: Text;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PR';
        Log.Insert();
    end;
}

// The ProcessingOnly reports of the unrestricted cells have a data item (the cells' reports do; a ProcessingOnly report without one has no cell).
report 50911 "RIP PP D"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { } }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PP D';
        Log.Insert();
    end;
}

report 50912 "RIP PR D"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { } }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ReqText; ReqText) { ApplicationArea = All; }
            }
        }
    }

    var
        ReqText: Text;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PR D';
        Log.Insert();
    end;
}

report 50913 "RIP Perm X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = r;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50915 "RIP Labels X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    labels { Hello = 'Hello'; }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50916 "RIP Def Layout X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/RipLayout.rdlc';
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

// Round 26: the features of the round 6 cells (corpus PR 2136, ReportInherentTwins.al:9172-11030).
report 50920 "RIP R1 X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/RipLayout.rdlc';
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 50921 "RIP R2 X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = rimd;
    dataset
    {
        dataitem(Row; "RIP Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RIP Row")
            {
                UseTemporary = true;
                DataItemTableView = sorting(Id);
                column(TmpId; Id) { }
            }
            trigger OnAfterGetRecord() begin Fill(Id); end;
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    local procedure Fill(N: Integer) begin Tmp.DeleteAll(); Tmp.Id := N * 10; Tmp.Insert(); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 50922 "RIP R3 X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { IncludeCaption = true; } column(Twice; Twice(Id)) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    labels { LblHello = 'Hello'; }
    local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 50923 "RIP R4 X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/RipLayout.rdlc';
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = rimd;
    dataset
    {
        dataitem(Row; "RIP Row")
        {
            RequestFilterFields = Id;
            column(Id; Id) { IncludeCaption = true; }
            column(Twice; Twice(Id)) { }
            dataitem(Tmp; "RIP Row")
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
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 50924 "RIP P1 X"
{
    UsageCategory = None;
    ProcessingOnly = true;
    InherentPermissions = X;
    Permissions = tabledata "RIP Log" = rimd;
    requestpage { layout { area(Content) { field(ReqNote; ReqNote) { ApplicationArea = All; } } } }
    var ReqNote: Text[30];
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Store(); end;
    local procedure Prepare() begin ReqNote := 'p'; end;
    local procedure Store() var Log: Record "RIP Log"; begin Log.Name := 'store'; Log.Insert(); end;
}

report 50925 "RIP P2 X"
{
    UsageCategory = None;
    ProcessingOnly = true;
    InherentPermissions = X;
    var Gl: Text[30];
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := Gl; Log.Insert(); end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
}

report 50926 "RIP P4 X"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset
    {
        dataitem(Row; "RIP Row")
        {
            RequestFilterFields = Id;
            trigger OnAfterGetRecord() var Log: Record "RIP Log"; begin Log.Name := 'rec'; Log.Insert(); end;
            trigger OnPostDataItem() var Log: Record "RIP Log"; begin Log.Name := 'postdi'; Log.Insert(); end;
        }
    }
}

report 50927 "RIP P5 X"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset
    {
        dataitem(D1; "RIP Row") { }
        dataitem(D2; "RIP Row") { }
        dataitem(D3; "RIP Row") { }
        dataitem(D4; "RIP Row") { trigger OnAfterGetRecord() var Log: Record "RIP Log"; begin Log.Name := 'd4'; Log.Insert(); end; }
    }
}

// Round 27: the whole reports and start forms of corpus PR 2136 round 7 (ReportInherentTwins.al:12359-13147).
report 50930 "RIP C1 X"
{
    UsageCategory = Tasks;
    ApplicationArea = All;
    Caption = 'RIP C1';
    ProcessingOnly = true;
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = r, tabledata "RIP Log" = rid, tabledata "RIP Row" = r;
    requestpage { layout { area(Content) { group(Options) { Caption = 'Options'; field(Verbose; Verbose) { ApplicationArea = All; Caption = 'Verbose'; ToolTip = 'More.'; } } } } }
    trigger OnPreReport() begin Prepare(); end;
    trigger OnPostReport() begin Finish(); end;
    procedure SetGuard(NewValue: Boolean) begin Guard := NewValue; end;
    local procedure Prepare() var Log: Record "RIP Log"; begin Log.Name := 'prepared'; Log.Insert(); end;
    local procedure Finish() var Log: Record "RIP Log"; begin Log.Name := 'finished'; Log.Insert(); end;
    var Guard: Boolean; Verbose: Boolean;
}

report 50931 "RIP C2 X"
{
    UsageCategory = Documents;
    ApplicationArea = All;
    Caption = 'RIP C2';
    DefaultLayout = RDLC;
    RDLCLayout = './src/RipLayout.rdlc';
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = r, tabledata "RIP Log" = r, tabledata "RIP Row" = r, tabledata "RIP Log" = r, tabledata "RIP Row" = r,
                  tabledata "RIP Log" = r, tabledata "RIP Row" = r, tabledata "RIP Log" = r, tabledata "RIP Row" = r;
    dataset
    {
        dataitem(Row; "RIP Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(1 .. 9));
            RequestFilterFields = Id;
            column(Id; Id) { }
            dataitem(Tmp; "RIP Row")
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

report 50932 "RIP Grants Let X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = rx;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 50933 "RIP Grants Up X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    Permissions = tabledata "RIP Row" = RIMD;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

codeunit 50990 "RIP Saver"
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

report 50917 "RIP Pin Init X"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnInitReport() begin end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50825 "RIP PP"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PP';
        Log.Insert();
    end;
}

// Shapes the probe did not measure (review round 3): other values of the property, a report with no trigger, an empty dataset and a
// reportextension. Each is refused on the head, where the Execute decision of the report is raised.
report 50826 "RIP LX"
{
    // InherentPermissions = x (lower case).
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = x;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP LX';
        Log.Insert();
    end;
}

report 50827 "RIP RX"
{
    // InherentPermissions = RX.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = RX;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP RX';
        Log.Insert();
    end;
}

report 50828 "RIP RR"
{
    // InherentPermissions = R.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = R;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP RR';
        Log.Insert();
    end;
}

report 50829 "RIP BX"
{
    // InherentPermissions = X and no trigger at all.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }
}

report 50832 "RIP ED"
{
    // InherentPermissions = X and no dataset.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP ED';
        Log.Insert();
    end;
}

report 50833 "RIP EB"
{
    // InherentPermissions = X, extended by a reportextension.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP EB';
        Log.Insert();
    end;
}

reportextension 50834 "RIP EBX" extends "RIP EB"
{
    dataset
    {
        add(Row)
        {
            column(IdAgain; Id) { }
        }
    }
}

// Round 4: shapes next to the probe's reports that the probe's reports do not have. Each is refused on the head where the Execute
// decision of the report is raised, before a routine of the report runs.
report 50853 "RIP IX"
{
    // InherentPermissions = X and an OnInitReport trigger.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }
    trigger OnInitReport()
    begin
    end;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP IX';
        Log.Insert();
    end;
}

report 50854 "RIP EN"
{
    // InherentEntitlements = X and no trigger at all.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }
}

report 50855 "RIP XL"
{
    // InherentPermissions = X with InherentEntitlements = x.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = x;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP XL';
        Log.Insert();
    end;
}

report 50856 "RIP XR"
{
    // InherentPermissions = X with InherentEntitlements = R.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = R;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP XR';
        Log.Insert();
    end;
}

report 50857 "RIP PX"
{
    // InherentPermissions = X and an OnPostReport trigger.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }
    trigger OnPostReport()
    begin
    end;

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP PX';
        Log.Insert();
    end;
}

report 50858 "RIP IT"
{
    // InherentPermissions = X and a trigger on its data item.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            begin
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := 'RIP IT';
        Log.Insert();
    end;
}

report 50859 "RIP Curr"
{
    // InherentPermissions = X; the trigger reads CurrReport.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    trigger OnPreReport()
    var
        Log: Record "RIP Log";
    begin
        Log.Name := CopyStr(CurrReport.ObjectId(false), 1, 50);
        Log.Insert();
    end;
}

report 50861 "RIP Proc"
{
    // InherentPermissions = X; procedures that read CurrReport.
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RIP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RipLayout.rdlc';
        }
    }

    procedure ObjId(): Text
    begin
        exit(CurrReport.ObjectId(false));
    end;

    procedure View(var R: Record "RIP Row")
    begin
        SetTableView(R);
    end;

    procedure UseRp(): Boolean
    begin
        exit(CurrReport.UseRequestPage());
    end;
}

// Round 24 (the review of 54a731bfba): reports with an OnInitReport, a procedure that starts its own report, and bodies that differ from
// the probe's in the columns, the log record's table and the data item's table.
table 50910 "RIP Log Other"
{
    fields { field(1; Number; Integer) { } }
    keys { key(PK; Number) { Clustered = true; } }
}

table 50911 "RIP Row Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50912 "RIP Calc"
{
    procedure Value(): Integer
    begin
        exit(7);
    end;
}

report 50903 "RIP Init Log X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnInitReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP init'; Log.Insert(); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50904 "RIP Init Quit E"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnInitReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP init'; Log.Insert(); CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50905 "RIP Init Quit B"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnInitReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP init'; Log.Insert(); CurrReport.Quit(); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50910 "RIP Self Helper"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Back: Codeunit "RIP Back"; begin Back.Go(); end;
}

codeunit 50945 "RIP Back"
{
    procedure Go()
    begin
        Report.Run(Report::"RIP Self Helper");
    end;
}

// ProcessingOnly: the only report with a public procedure that a cell measured (corpus PR 2136, ReportInherentTwins.al P2, :9172-11030).
report 50906 "RIP Self"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { } }
    procedure Touch() begin end;
    procedure Again() begin Report.Run(Report::"RIP Self"); end;
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50907 "RIP Col Call"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } column(Calc; Calc.Value()) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    var Calc: Codeunit "RIP Calc";
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

report 50908 "RIP Log Other X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log Other"; begin Log.Number := 1; Log.Insert(); end;
}

report 50909 "RIP Row Other X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row Other") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); end;
}

// Round 29: shapes the reduced gate refuses or serves by what its cells ran (ReportInherentTwins.al).
// An RDLC report that quits in OnPreReport: no cell quits an RDLC report.
report 50934 "RIP Quit RDLC X"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RIP Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/RipLayout.rdlc'; } }
    trigger OnPreReport() var Log: Record "RIP Log"; begin Log.Name := 'RIP pre'; Log.Insert(); CurrReport.Quit(); end;
}

// A report without the property whose code starts a served report: a start by the code of a report.
report 50935 "RIP Starter"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Row; "RIP Row") { } }
    trigger OnPreReport() begin Report.Run(Report::"RIP P1 X", false); end;
}

codeunit 50991 "RIP Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnGo() begin end;
}

codeunit 50992 "RIP Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RIP Pub", 'OnGo', '', false, false)]
    local procedure Start() begin Report.Run(Report::"RIP P1 X", false); end;
}

