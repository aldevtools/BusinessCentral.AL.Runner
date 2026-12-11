// Starts of reports that declare InherentPermissions = X, InherentEntitlements = X or both, directly and from an event subscriber, under
// one set that grants Execute on every codeunit and on no report (RSU D), under such a set that is not fully composed (RSU F) and under
// one that grants Execute on reports (RSU G); and a static Report.SaveAs of a report that a SubstituteReport subscriber replaced by a
// report with InherentPermissions = X. The probe of corpus PR 2075 starts the reports directly, under complete sets, with no
// subscriber: the head refuses every other start of a report that declares either property. Each cell records the error text and
// code, the SaveAs Boolean (read where the SaveAs is made: in the subscriber for a subscriber's start) and whether OnPreReport ran
// (the RSU Log rows).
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

permissionset 50941 "RSU F"
{
    Assignable = true;
    IncludedPermissionSets = "RSU No Such Set";
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X;
}

permissionset 50943 "RSU H"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X, report "RSU SubPlain" = X;
}

permissionset 50942 "RSU G"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X, report * = X;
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
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU From';
        Log.Insert();
        Obs.Add('pre');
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
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU To';
        Log.Insert();
        Obs.Add('pre');
    end;
}

report 50922 "RSU Ent"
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

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU Ent';
        Log.Insert();
        Obs.Add('pre');
    end;
}

report 50923 "RSU X"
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

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU X';
        Log.Insert();
        Obs.Add('pre');
    end;
}

report 50924 "RSU Both"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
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
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU Both';
        Log.Insert();
        Obs.Add('pre');
    end;
}

report 50925 "RSU XInit"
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
        Obs.Add('init');
    end;

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU XInit';
        Log.Insert();
        Obs.Add('pre');
    end;
}

report 50926 "RSU XQuit"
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
        Obs.Add('init');
        CurrReport.Quit();
    end;

    trigger OnPreReport()
    var
        Log: Record "RSU Log";
        Obs: Codeunit "RSU Obs";
    begin
        Log.Name := 'RSU XQuit';
        Log.Insert();
        Obs.Add('pre');
    end;
}

// What a start did, kept past the rollback of asserterror: a SingleInstance codeunit is not rolled back, a table row is.
codeunit 50955 "RSU Obs"
{
    SingleInstance = true;

    var
        Seen: Text;
        SaveResult: Text;
        QuitOn: Boolean;

    procedure Reset()
    begin
        Seen := '';
        SaveResult := '';
        QuitOn := false;
    end;

    procedure SetQuit(Value: Boolean)
    begin
        QuitOn := Value;
    end;

    procedure QuitNow(): Boolean
    begin
        exit(QuitOn);
    end;

    procedure Add(What: Text)
    begin
        if Seen <> '' then
            Seen += ',';
        Seen += What;
    end;

    procedure SetResult(Result: Boolean)
    begin
        SaveResult := Format(Result);
    end;

    procedure Triggers(): Text
    begin
        exit(Seen);
    end;

    procedure Result(): Text
    begin
        exit(SaveResult);
    end;
}

report 50936 "RSU SelfQuit"
{
    // InherentPermissions = X, with OnInitReport that logs and quits while the Obs flag is set and a procedure that starts a fresh copy of itself by id.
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

    procedure Touch()
    begin
    end;

    procedure Again()
    begin
        Report.Run(Report::"RSU SelfQuit");
    end;

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('init');
        if Obs.QuitNow() then
            CurrReport.Quit();
    end;

    trigger OnPreReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('pre');
    end;
}

report 50937 "RSU SelfLog"
{
    // InherentPermissions = X, with OnInitReport that logs and a procedure that starts a fresh copy of itself by id.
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

    procedure Touch()
    begin
    end;

    procedure Again()
    begin
        Report.Run(Report::"RSU SelfLog");
    end;

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('init');
    end;

    trigger OnPreReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('pre');
    end;
}

report 50947 "RSU SelfSub"
{
    // InherentPermissions = X; a SubstituteReport subscriber replaces it by the plain RSU SubPlain; its procedures start it again by id.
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

    procedure Touch()
    begin
    end;

    procedure AgainSave()
    var
        OutS: OutStream;
        Row: Record "RSU Row" temporary;
        Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        Result := Report.SaveAs(Report::"RSU SelfSub", '', ReportFormat::Xml, OutS);
    end;

    procedure AgainRun()
    begin
        Report.Run(Report::"RSU SelfSub");
    end;

    trigger OnInitReport()
    var
        Obs: Codeunit "RSU Obs";
    begin
        Obs.Add('original init');
    end;
}

report 50948 "RSU SubPlain"
{
    // No property: the replacement. Its OnInitReport logs and quits.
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
        Obs.Add('replacement init');
        CurrReport.Quit();
    end;
}

codeunit 50952 "RSU Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnStart(Which: Integer)
    begin
    end;
}

// The one place a start is made, so a direct start and a subscriber's start are the same statement.
codeunit 50954 "RSU Start"
{
    procedure Start(Which: Integer; var OutS: OutStream)
    var
        Obs: Codeunit "RSU Obs";
        Result: Boolean;
    begin
        case Which of
            11:
                Report.Run(Report::"RSU X");
            12:
                Report.RunModal(Report::"RSU X");
            13:
                begin
                    Result := Report.SaveAs(Report::"RSU X", '', ReportFormat::Xml, OutS);
                    Obs.SetResult(Result);
                    Error('RSU save %1', Result);
                end;
            21:
                Report.Run(Report::"RSU Ent");
            22:
                Report.RunModal(Report::"RSU Ent");
            23:
                begin
                    Result := Report.SaveAs(Report::"RSU Ent", '', ReportFormat::Xml, OutS);
                    Obs.SetResult(Result);
                    Error('RSU save %1', Result);
                end;
            41:
                Report.Run(Report::"RSU XInit");
            42:
                Report.RunModal(Report::"RSU XInit");
            51:
                Report.Run(Report::"RSU XQuit");
            52:
                Report.RunModal(Report::"RSU XQuit");
            31:
                Report.Run(Report::"RSU Both");
            32:
                Report.RunModal(Report::"RSU Both");
            33:
                begin
                    Result := Report.SaveAs(Report::"RSU Both", '', ReportFormat::Xml, OutS);
                    Obs.SetResult(Result);
                    Error('RSU save %1', Result);
                end;
        end;
    end;
}

// Which < 100: the subscriber's own body makes the start. 100 and above: it calls the RSU Start helper instead.
codeunit 50953 "RSU Ent Sub"
{
    var
        OutS: OutStream;
        Row: Record "RSU Row" temporary;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RSU Pub", 'OnStart', '', false, false)]
    local procedure OnStart(Which: Integer)
    var
        Start: Codeunit "RSU Start";
        Obs: Codeunit "RSU Obs";
        Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        if Which >= 100 then
            Start.Start(Which - 100, OutS)
        else
            case Which of
                11:
                    Report.Run(Report::"RSU X");
                12:
                    Report.RunModal(Report::"RSU X");
                13:
                    begin
                        Result := Report.SaveAs(Report::"RSU X", '', ReportFormat::Xml, OutS);
                        Obs.SetResult(Result);
                        Error('RSU save %1', Result);
                    end;
                21:
                    Report.Run(Report::"RSU Ent");
                22:
                    Report.RunModal(Report::"RSU Ent");
                23:
                    begin
                        Result := Report.SaveAs(Report::"RSU Ent", '', ReportFormat::Xml, OutS);
                        Obs.SetResult(Result);
                        Error('RSU save %1', Result);
                    end;
                41:
                    Report.Run(Report::"RSU XInit");
                42:
                    Report.RunModal(Report::"RSU XInit");
                51:
                    Report.Run(Report::"RSU XQuit");
                52:
                    Report.RunModal(Report::"RSU XQuit");
                31:
                    Report.Run(Report::"RSU Both");
                32:
                    Report.RunModal(Report::"RSU Both");
                33:
                    begin
                        Result := Report.SaveAs(Report::"RSU Both", '', ReportFormat::Xml, OutS);
                        Obs.SetResult(Result);
                        Error('RSU save %1', Result);
                    end;
            end;
    end;
}

codeunit 50950 "RSU Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        if ReportId = Report::"RSU From" then
            NewReportId := Report::"RSU To";
        if ReportId = Report::"RSU SelfSub" then
            NewReportId := Report::"RSU SubPlain";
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

    // Which: 11-33 a direct start (report 1 X, 2 Ent, 3 Both; 1 Run, 2 RunModal, 3 SaveAs), 111-133 the same start in the body of a
    // subscriber, 211-233 from a helper the subscriber calls, 0 the SaveAs of a substituted report.
    procedure Observe(Role: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RSU Row";
        Obs: Codeunit "RSU Obs";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Obs.Reset();
        Lower.SetExact(Role);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        Lower.Restore();
        ClearLastError();
        // Triggers that ran and the SaveAs Boolean come from the SingleInstance RSU Obs: the log rows are rolled back with the error.
        exit(ErrorText + '|' + ErrorCode + '|triggers=' + Obs.Triggers() + '|saveas=' + Obs.Result());
    end;

    local procedure Op(Which: Integer)
    var
        Result: Boolean;
        Pub: Codeunit "RSU Pub";
        Start: Codeunit "RSU Start";
    begin
        if Which = 0 then begin
            Result := Report.SaveAs(Report::"RSU From", '', ReportFormat::Xml, OutS);
            Commit();
            Error('RSU no error %1', Result);
        end;
        if Which >= 100 then
            Pub.OnStart(Which - 100)
        else
            Start.Start(Which, OutS);
        Commit();
        Error('RSU ran');
    end;
}

// The report variables are globals of this codeunit, which the test makes (and initialises) before the lowering; main refuses a
// codeunit with such a global, so these cells are apart from RSU Cells. Which: 61 and 62 a procedure of the report variable starts a
// fresh copy of the same report by id (same-report caller), 63 and 64 the test code starts it (test-code caller); the fresh copy's
// OnInitReport quits for RSU SelfQuit.
codeunit 50946 "RSU Self Cells"
{
    var
        Lower: Codeunit "RSU Lower";
        SelfQuit: Report "RSU SelfQuit";
        SelfLog: Report "RSU SelfLog";
        SelfSub: Report "RSU SelfSub";

    procedure Observe(Role: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RSU Row";
        Obs: Codeunit "RSU Obs";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        SelfQuit.Touch();
        SelfLog.Touch();
        SelfSub.Touch();
        Obs.Reset();
        Obs.SetQuit(true);
        Lower.SetExact(Role);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|triggers=' + Obs.Triggers());
    end;

    local procedure Op(Which: Integer)
    var
        OutS: OutStream;
        Row: Record "RSU Row" temporary;
        Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        case Which of
            71:
                SelfSub.AgainSave();
            72:
                SelfSub.AgainRun();
            73:
                Result := Report.SaveAs(Report::"RSU SelfSub", '', ReportFormat::Xml, OutS);
            74:
                Report.Run(Report::"RSU SelfSub");
            61:
                SelfQuit.Again();
            62:
                SelfLog.Again();
            63:
                Report.Run(Report::"RSU SelfQuit");
            64:
                Report.Run(Report::"RSU SelfLog");
        end;
        Commit();
        Error('RSU ran');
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
    procedure Run_X_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 11));
    end;
}

codeunit 50963 "RSU Tests 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_X_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 12));
    end;
}

codeunit 50964 "RSU Tests 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_X_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 13));
    end;
}

codeunit 50965 "RSU Tests 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Ent_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 21));
    end;
}

codeunit 50966 "RSU Tests 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_Ent_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 22));
    end;
}

codeunit 50967 "RSU Tests 7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 23));
    end;
}

codeunit 50968 "RSU Tests 8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Both_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 31));
    end;
}

codeunit 50969 "RSU Tests 9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_Both_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 32));
    end;
}

codeunit 50970 "RSU Tests 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Both_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 33));
    end;
}

codeunit 50971 "RSU Tests 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_Direct_ExecuteGranted()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU G', 11));
    end;
}

codeunit 50972 "RSU Tests 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_Direct_ExecuteGranted()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU G', 23));
    end;
}

codeunit 50973 "RSU Tests 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_Direct_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 11));
    end;
}

codeunit 50974 "RSU Tests 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_Direct_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 23));
    end;
}

codeunit 50975 "RSU Tests 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Both_Direct_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 33));
    end;
}

codeunit 50976 "RSU Tests 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 111));
    end;
}

codeunit 50977 "RSU Tests 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_X_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 112));
    end;
}

codeunit 50978 "RSU Tests 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_X_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 113));
    end;
}

codeunit 50979 "RSU Tests 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Ent_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 121));
    end;
}

codeunit 50980 "RSU Tests 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_Ent_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 122));
    end;
}

codeunit 50981 "RSU Tests 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 123));
    end;
}

codeunit 50982 "RSU Tests 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Both_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 131));
    end;
}

codeunit 50983 "RSU Tests 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_Both_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 132));
    end;
}

codeunit 50984 "RSU Tests 24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Both_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 133));
    end;
}

codeunit 50985 "RSU Tests 25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_FromSubscriber_ExecuteGranted()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU G', 111));
    end;
}

codeunit 50986 "RSU Tests 26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_FromSubscriber_ExecuteGranted()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU G', 123));
    end;
}

codeunit 50987 "RSU Tests 27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_FromSubscriber_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 111));
    end;
}

codeunit 50988 "RSU Tests 28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_FromSubscriber_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 123));
    end;
}

codeunit 50989 "RSU Tests 29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Both_FromSubscriber_Incomplete()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU F', 133));
    end;
}

codeunit 50990 "RSU Tests 90"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_FromSubscriberHelper()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 211));
    end;
}

codeunit 50991 "RSU Tests 91"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Ent_FromSubscriberHelper()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 223));
    end;
}

codeunit 50927 "RSU Tests 32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_Direct_NoInit()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 11));
    end;
}

codeunit 50928 "RSU Tests 33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_XInit_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 41));
    end;
}

codeunit 50929 "RSU Tests 34"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_XInit_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 42));
    end;
}

codeunit 50930 "RSU Tests 35"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_XQuit_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 51));
    end;
}

codeunit 50931 "RSU Tests 36"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_XQuit_Direct()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 52));
    end;
}

codeunit 50932 "RSU Tests 37"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_XInit_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 141));
    end;
}

codeunit 50933 "RSU Tests 38"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_XInit_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 142));
    end;
}

codeunit 50934 "RSU Tests 39"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_XQuit_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 151));
    end;
}

codeunit 50935 "RSU Tests 40"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Modal_XQuit_FromSubscriber()
    var
        Cells: Codeunit "RSU Cells";
    begin
        Error(Cells.Observe('RSU D', 152));
    end;
}

codeunit 50938 "RSU Tests 60"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfQuit_SameReportCaller_Complete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 61));
    end;
}

codeunit 50939 "RSU Tests 61"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfLog_SameReportCaller_Complete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 62));
    end;
}

codeunit 50940 "RSU Tests 62"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfQuit_TestCodeCaller_Complete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 63));
    end;
}

codeunit 50941 "RSU Tests 63"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfLog_TestCodeCaller_Complete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 64));
    end;
}

codeunit 50942 "RSU Tests 64"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfQuit_SameReportCaller_Incomplete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU F', 61));
    end;
}

codeunit 50943 "RSU Tests 65"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfLog_SameReportCaller_Incomplete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU F', 62));
    end;
}

codeunit 50944 "RSU Tests 66"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfQuit_TestCodeCaller_Incomplete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU F', 63));
    end;
}

codeunit 50945 "RSU Tests 67"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SelfLog_TestCodeCaller_Incomplete()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU F', 64));
    end;
}

codeunit 50900 "RSU Tests 70"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubSaveOwnProcedure_ReplacementGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU H', 71));
    end;
}

codeunit 50901 "RSU Tests 71"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubRunOwnProcedure_ReplacementGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU H', 72));
    end;
}

codeunit 50902 "RSU Tests 72"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubSaveTestCode_ReplacementGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU H', 73));
    end;
}

codeunit 50903 "RSU Tests 73"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubRunTestCode_ReplacementGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU H', 74));
    end;
}

codeunit 50904 "RSU Tests 74"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubSaveOwnProcedure_NothingGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 71));
    end;
}

codeunit 50905 "RSU Tests 75"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubRunOwnProcedure_NothingGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 72));
    end;
}

codeunit 50906 "RSU Tests 76"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubSaveTestCode_NothingGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 73));
    end;
}

codeunit 50907 "RSU Tests 77"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_SubRunTestCode_NothingGranted()
    var
        Cells: Codeunit "RSU Self Cells";
    begin
        Error(Cells.Observe('RSU D', 74));
    end;
}

// Substitution cells whose caller has no report variable (main accepts the codeunit): GetSubstituteReportId and Run, RunModal and
// Execute by id, the property on the original only, the replacement only, or neither. A replacement logs and quits in OnInitReport.
report 50908 "RSU IdOrigX"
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
        Obs.Add('origX init');
    end;
}

report 50909 "RSU IdReplPlain"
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
        Obs.Add('replPlain init');
        CurrReport.Quit();
    end;
}

report 50910 "RSU IdOrigPlain"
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
        Obs.Add('origPlain init');
    end;
}

report 50911 "RSU IdReplX"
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
        Obs.Add('replX init');
        CurrReport.Quit();
    end;
}

report 50912 "RSU IdOrigNone"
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
        Obs.Add('origNone init');
    end;
}

report 50913 "RSU IdReplNone"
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
        Obs.Add('replNone init');
        CurrReport.Quit();
    end;
}

codeunit 50914 "RSU Id Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        if ReportId = Report::"RSU IdOrigX" then
            NewReportId := Report::"RSU IdReplPlain";
        if ReportId = Report::"RSU IdOrigPlain" then
            NewReportId := Report::"RSU IdReplX";
        if ReportId = Report::"RSU IdOrigNone" then
            NewReportId := Report::"RSU IdReplNone";
    end;
}

permissionset 50916 "RSU I"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X, report "RSU IdReplPlain" = X, report "RSU IdReplNone" = X;
}

permissionset 50917 "RSU J"
{
    Assignable = true;
    Permissions = tabledata "RSU Row" = RIMD, tabledata "RSU Log" = RIMD, codeunit * = X, report * = X;
}

codeunit 50915 "RSU Id Cells"
{
    var
        Lower: Codeunit "RSU Lower";

    // Which: 1 original with the property on it only, 2 replacement only, 3 neither. Role '' leaves the session unlowered.
    procedure Observe(Role: Code[20]; Which: Integer; Start: Integer): Text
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
        Obs.SetQuit(true);
        case Which of
            1:
                Id := Report::"RSU IdOrigX";
            2:
                Id := Report::"RSU IdOrigPlain";
            3:
                Id := Report::"RSU IdOrigNone";
        end;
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
        Answer: Integer;
    begin
        case Start of
            0:
                begin
                    Answer := Report.GetSubstituteReportId(Id);
                    Error('id=%1', Answer);
                end;
            1:
                Report.Run(Id);
            2:
                Report.RunModal(Id);
            3:
                Report.Execute(Id, '');
        end;
        Commit();
        Error('RSU ran');
    end;
}

codeunit 50918 "RSU Id Tests 50918"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetSubstituteId_PropOnOriginal_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 1, 0));
    end;

    [Test]
    procedure GetSubstituteId_PropOnReplacement_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 2, 0));
    end;

    [Test]
    procedure GetSubstituteId_NoProp_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 3, 0));
    end;
}

codeunit 50919 "RSU Id Tests 50919"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetSubstituteId_PropOnOriginal_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 1, 0));
    end;

    [Test]
    procedure GetSubstituteId_PropOnReplacement_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 2, 0));
    end;

    [Test]
    procedure GetSubstituteId_NoProp_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 3, 0));
    end;
}

codeunit 50949 "RSU Id Tests 50949"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnOriginal_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 1, 1));
    end;

    [Test]
    procedure RunModal_PropOnOriginal_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 1, 2));
    end;

    [Test]
    procedure Execute_PropOnOriginal_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 1, 3));
    end;
}

codeunit 50956 "RSU Id Tests 50956"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnOriginal_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 1, 1));
    end;

    [Test]
    procedure RunModal_PropOnOriginal_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 1, 2));
    end;

    [Test]
    procedure Execute_PropOnOriginal_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 1, 3));
    end;
}

codeunit 50957 "RSU Id Tests 50957"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnOriginal_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 1, 1));
    end;

    [Test]
    procedure RunModal_PropOnOriginal_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 1, 2));
    end;

    [Test]
    procedure Execute_PropOnOriginal_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 1, 3));
    end;
}

codeunit 50958 "RSU Id Tests 50958"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnReplacement_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 2, 1));
    end;

    [Test]
    procedure RunModal_PropOnReplacement_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 2, 2));
    end;

    [Test]
    procedure Execute_PropOnReplacement_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 2, 3));
    end;
}

codeunit 50992 "RSU Id Tests 50992"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnReplacement_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 2, 1));
    end;

    [Test]
    procedure RunModal_PropOnReplacement_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 2, 2));
    end;

    [Test]
    procedure Execute_PropOnReplacement_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 2, 3));
    end;
}

codeunit 50993 "RSU Id Tests 50993"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_PropOnReplacement_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 2, 1));
    end;

    [Test]
    procedure RunModal_PropOnReplacement_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 2, 2));
    end;

    [Test]
    procedure Execute_PropOnReplacement_Unlowered()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('', 2, 3));
    end;
}

codeunit 50994 "RSU Id Tests 50994"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_NoProp_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 3, 1));
    end;

    [Test]
    procedure RunModal_NoProp_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 3, 2));
    end;

    [Test]
    procedure Execute_NoProp_ReplGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU I', 3, 3));
    end;
}

codeunit 50995 "RSU Id Tests 50995"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_NoProp_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 3, 1));
    end;

    [Test]
    procedure RunModal_NoProp_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 3, 2));
    end;

    [Test]
    procedure Execute_NoProp_AllReportsGranted()
    var
        Cells: Codeunit "RSU Id Cells";
    begin
        Error(Cells.Observe('RSU J', 3, 3));
    end;
}
