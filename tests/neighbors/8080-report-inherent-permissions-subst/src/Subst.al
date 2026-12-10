// A static Report.SaveAs of a report that a SubstituteReport subscriber replaced by a report with InherentPermissions = X, under one set
// that grants Execute on every codeunit and on no report. The probe of corpus PR 2075 has no subscriber, so which report BC checks is
// not measured: the head refuses the start for a report that declares either property, on either side of the substitution.
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50930 "RSU Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50931 "RSU Log"
{
    fields { field(1; Name; Text[50]) { } }
    keys { key(PK; Name) { Clustered = true; } }
}

permissionset 50940 "RSU D"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X;
}

report 50920 "RSU From"
{
    // No property; the subscriber replaces it.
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

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
    begin
        Log.Name := 'RSU From';
        Log.Insert();
    end;
}

report 50921 "RSU To"
{
    // InherentPermissions = X, the report the subscriber sets.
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

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
    begin
        Log.Name := 'RSU To';
        Log.Insert();
    end;
}

report 50922 "RSU Ent"
{
    // InherentEntitlements = X: the probe's ae_ shape, started directly and from an event subscriber.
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

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
    begin
        Log.Name := 'RSU Ent';
        Log.Insert();
    end;
}

codeunit 50952 "RSU Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnStart(Which: Integer)
    begin
    end;
}

codeunit 50953 "RSU Ent Sub"
{
    var
        OutS: OutStream;
        Row: Record "RSU Row" temporary;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RSU Pub", 'OnStart', '', false, false)]
    local procedure OnStart(Which: Integer)
    var
        Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        if Which = 1 then
            Report.Run(Report::"RSU Ent")
        else
            Result := Report.SaveAs(Report::"RSU Ent", '', ReportFormat::Xml, OutS);
    end;
}

codeunit 50950 "RSU Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        if ReportId = Report::"RSU From" then
            NewReportId := Report::"RSU To";
    end;
}

codeunit 50951 "RSU Lower"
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

// A test that lowers nothing and names no report, so a test of the app runs on both binaries and the table compares them.
codeunit 50959 "RSU Baseline"
{
    Subtype = Test;

    [Test]
    procedure Baseline_NoLowering()
    begin
    end;
}

codeunit 50960 "RSU Cells"
{
    var
        Lower: Codeunit "RSU Lower";
        Row: Record "RSU Row" temporary;
        Log: Record "RSU Log";
        OutS: OutStream;

    procedure Observe(Role: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RSU Row";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Lower.SetExact(Role);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|' + Format(Log.Count()));
    end;

    local procedure Op(Which: Integer)
    var
        Result: Boolean;
        Pub: Codeunit "RSU Pub";
    begin
        case Which of
            1:
                Report.Run(Report::"RSU Ent");
            2:
                Result := Report.SaveAs(Report::"RSU Ent", '', ReportFormat::Xml, OutS);
            3:
                Pub.OnStart(1);
            4:
                Pub.OnStart(2);
            else
                Result := Report.SaveAs(Report::"RSU From", '', ReportFormat::Xml, OutS);
        end;
        Commit();
        Error('RSU no error %1', Result);
    end;
}

codeunit 50961 "RSU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Substituted_To_X()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 0));
    end;
}

codeunit 50962 "RSU Tests 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Entitlements_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 1));
    end;
}

codeunit 50963 "RSU Tests 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 2));
    end;
}

codeunit 50964 "RSU Tests 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Entitlements_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 3));
    end;
}

codeunit 50965 "RSU Tests 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 4));
    end;
}
