// A start after a SubstituteReport subscriber selected another report keeps main's answer on the head (issue 8080: substitution is
// not served; corpus PR 2136 measured Run, RunModal and Execute for a follow-up). Every row here equals main, so the app has no
// differences entry. The caller has no report variable, so main does not refuse the codeunit. Originals A..E are replaced by: A a
// report with InherentPermissions = X, B one with InherentEntitlements = X, C one with InherentPermissions = X and no OnInitReport,
// D a plain report (the original declares InherentPermissions = X), E a plain report (neither declares). A replacement logs its
// OnInitReport and quits. Each cell starts the original by id (Run, RunModal, Execute, SaveAs, RunRequestPage) or asks for its
// substitute (GetSubstituteReportId), unlowered, under a set that grants Execute on no report, and under one that grants Execute on
// every report; each records the error text and code and the triggers that ran.
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50900 "RSU Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 50901 "RSU D"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, codeunit * = X;
}

permissionset 50902 "RSU J"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, codeunit * = X, report * = X;
}

codeunit 50903 "RSU Obs"
{
    SingleInstance = true;

    var
        Seen: Text;
        Boom: Boolean;

    procedure Reset()
    begin
        Seen := '';
        Boom := false;
    end;

    procedure SetBoom(Value: Boolean)
    begin
        Boom := Value;
    end;

    procedure BoomOn(): Boolean
    begin
        exit(Boom);
    end;

    procedure Add(What: Text)
    begin
        if Seen <> '' then
            Seen += ',';
        Seen += What;
    end;

    procedure Triggers(): Text
    begin
        exit(Seen);
    end;
}

codeunit 50904 "RSU Lower"
{
    var
        H: DotNet PermissionTestHelper;

    procedure SetExact(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet(Role);
    end;

    procedure Restore()
    begin
        H.Clear();
    end;
}

report 50907 "RSU OrigA"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigA init');
    end;
}

report 50908 "RSU OrigB"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigB init');
    end;
}

report 50909 "RSU OrigC"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigC init');
    end;
}

report 50910 "RSU OrigD"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigD init');
    end;
}

report 50911 "RSU OrigE"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigE init');
    end;
}

report 50912 "RSU ReplX"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('ReplX init');
        CurrReport.Quit();
    end;
}

report 50913 "RSU ReplEnt"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('ReplEnt init');
        CurrReport.Quit();
    end;
}

report 50914 "RSU ReplNoInit"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }
}

report 50915 "RSU ReplPlain"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('ReplPlain init');
        CurrReport.Quit();
    end;
}

report 50916 "RSU OrigF"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('OrigF init');
    end;
}

report 50917 "RSU ReplBoth"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('ReplBoth init');
        CurrReport.Quit();
    end;
}

// A declaring report the bound subscriber leaves as it was: served (corpus PR 2136 round 9, :14021-:14111).
report 50921 "RSU OrigU"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RSU Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/RsuLayout.rdlc';
        }
    }
}

codeunit 50905 "RSU Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('SubstituteReport');
        case ReportId of
            Report::"RSU OrigF":
                NewReportId := Report::"RSU ReplBoth";
            Report::"RSU OrigA":
                NewReportId := Report::"RSU ReplX";
            Report::"RSU OrigB":
                NewReportId := Report::"RSU ReplEnt";
            Report::"RSU OrigC":
                NewReportId := Report::"RSU ReplNoInit";
            Report::"RSU OrigD":
                NewReportId := Report::"RSU ReplPlain";
            Report::"RSU OrigE":
                NewReportId := Report::"RSU ReplPlain";
        end;
    end;
}

codeunit 50918 "RSU Printers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure OnSetupPrinters(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('SetupPrinters');
        if Obs.BoomOn() then
            Error('printers boom');
    end;
}

codeunit 50906 "RSU Cells"
{
    var
        Lower: Codeunit "RSU Lower";

    // Pair: 1 A, 2 B, 3 C, 4 D, 5 E, 6 F (both properties, InherentEntitlements first), 7 U (InherentPermissions = X, never substituted). Start: 0 GetSubstituteReportId, 1 Run, 2 RunModal, 3 Execute, 4 SaveAs, 5 RunRequestPage, 6 RunRequestPage with a SetupPrinters subscriber that calls Error.
    procedure Observe(Role: Code[20]; Pair: Integer; Start: Integer): Text
    var
        Seeded: Record "RSU Row";
        Obs: Codeunit "RSU Obs";
        ErrorText: Text;
        ErrorCode: Text;
        Id: Integer;
    begin
        Seeded.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Obs.Reset();
        case Pair of
            1:
                Id := Report::"RSU OrigA";
            2:
                Id := Report::"RSU OrigB";
            3:
                Id := Report::"RSU OrigC";
            4:
                Id := Report::"RSU OrigD";
            5:
                Id := Report::"RSU OrigE";
            6:
                Id := Report::"RSU OrigF";
            7:
                Id := Report::"RSU OrigU";
        end;
        Obs.SetBoom(Start = 6);
        if Role <> '' then
            Lower.SetExact(Role);
        asserterror Op(Start, Id);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        if Role <> '' then
            Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|triggers=' + Obs.Triggers());
    end;

    local procedure Op(Start: Integer; Id: Integer)
    var
        Row: Record "RSU Row" temporary;
        OutS: OutStream;
        Result: Boolean;
        Answer: Text;
        SubId: Integer;
    begin
        Row.Data.CreateOutStream(OutS);
        case Start of
            0:
                begin
                    SubId := Report.GetSubstituteReportId(Id);
                    Error('substitute=%1', SubId);
                end;
            1:
                Report.Run(Id);
            2:
                Report.RunModal(Id);
            3:
                Report.Execute(Id, '');
            4:
                Result := Report.SaveAs(Id, '', ReportFormat::Xml, OutS);
            5, 6:
                Answer := Report.RunRequestPage(Id);
        end;
        Commit();
        Error('RSU ran');
    end;
}

codeunit 50919 "RSU Baseline"
{
    Subtype = Test;

    [Test]
    procedure Baseline_NoLowering()
    begin
    end;
}

codeunit 50920 "RSU Tests 50920"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetSubstituteId_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 0));
    end;

    [Test]
    procedure Run_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 1));
    end;

    [Test]
    procedure RunModal_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 2));
    end;

    [Test]
    procedure Execute_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 3));
    end;

    [Test]
    procedure SaveAs_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 4));
    end;

    [Test]
    procedure RunRequestPage_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 5));
    end;

    [Test]
    procedure RunRequestPagePrintersError_ReplX_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 1, 6));
    end;
}

codeunit 50923 "RSU Tests 50923"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetSubstituteId_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 0));
    end;

    [Test]
    procedure Run_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 1));
    end;

    [Test]
    procedure RunModal_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 2));
    end;

    [Test]
    procedure Execute_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 3));
    end;

    [Test]
    procedure SaveAs_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 4));
    end;

    [Test]
    procedure RunRequestPage_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 5));
    end;

    [Test]
    procedure RunRequestPagePrintersError_OrigXToPlain_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 4, 6));
    end;
}

codeunit 50926 "RSU Tests 50926"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetSubstituteId_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 0));
    end;

    [Test]
    procedure Run_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 1));
    end;

    [Test]
    procedure RunModal_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 2));
    end;

    [Test]
    procedure Execute_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 3));
    end;

    [Test]
    procedure SaveAs_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 4));
    end;

    [Test]
    procedure RunRequestPage_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 5));
    end;

    [Test]
    procedure RunRequestPagePrintersError_ReplX_NoReportExecute()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1, 6));
    end;
}

codeunit 50922 "RSU Tests 50922"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // No difference: a bound SubstituteReport subscriber that leaves the id of a declaring report as it was is main's refusal.
    [Test]
    procedure Run_Unchanged_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 7, 1));
    end;

    [Test]
    procedure RunModal_Unchanged_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 7, 2));
    end;

    [Test]
    procedure Execute_Unchanged_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 7, 3));
    end;

    [Test]
    procedure SaveAs_Unchanged_Unlowered()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('', 7, 4));
    end;
}
