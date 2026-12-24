// Each test checks BC's answer, so a changed answer and a refusal both show as a difference.
codeunit 50150 "NB PR Lib"
{
    procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}
table 50100 "NB PR Buffer"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
codeunit 50151 "NB PR 0 Ext_NoPayload_SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_NoPayload_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('none');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out);
        Check(Log.Take(), '0[];1[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50152 "NB PR 1 Ext_Unknown_SaveAsXm"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_Unknown_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50153 "NB PR 2 Ext_Unknown_Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_Unknown_Variable()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
        Rep: Report "NB PR One";
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Rep.SaveAs('', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50154 "NB PR 3 Ext_Unknown_UsedResu"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_Unknown_UsedResult()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        Check(Format(Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out)), Format(false));
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50155 "NB PR 4 Ext_Accepted_SaveAsX"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_Accepted_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('accepted');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out);
        Check(Log.Take(), '0[];1[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50156 "NB PR 5 Ext_BoolVersion_Save"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_BoolVersion_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('bool-version');
        Buffer.Data.CreateOutStream(Out);
        // {"version":true}: BC 28.5 raises (standalone run of this app; PRVTests.Codeunit.al Matrix_M_version, cell bool, corpus PR 2623).
        asserterror Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50157 "NB PR 6 Ext_Error_SaveAsXml"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ext_Error_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('error');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"NB PR One", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'ext boom');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50158 "NB PR 7 TwoExts_Order_SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoExts_Order_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('none');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NB PR Two", '', ReportFormat::Xml, Out);
        Check(Log.Take(), '0[];1[];2[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50159 "NB PR 8 Base_Unknown_SaveAsX"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Base_Unknown_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"NB PR Base", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50160 "NB PR 9 Base_Accepted_SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Base_Accepted_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-accepted');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NB PR Base", '', ReportFormat::Xml, Out);
        Check(Log.Take(), '0[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50161 "NB PR 10 Base_BoolVersion_Sav"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Base_BoolVersion_SaveAsXml()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-bool-version');
        Buffer.Data.CreateOutStream(Out);
        // {"version":true}: BC 28.5 raises (standalone run of this app; PRVTests.Codeunit.al Matrix_M_version, cell bool, corpus PR 2623).
        asserterror Report.SaveAs(Report::"NB PR Base", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50162 "NB PR 11 Proc_Ext_NoPayload_R"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Proc_Ext_NoPayload_Run()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('none');
        Buffer.Data.CreateOutStream(Out);
        Report.Run(Report::"NB PR Proc", false);
        Check(Log.Take(), '0[];1[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50163 "NB PR 12 Proc_Ext_Unknown_Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Proc_Ext_Unknown_Run()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.Run(Report::"NB PR Proc", false);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50164 "NB PR 13 Proc_Ext_Accepted_Ru"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Proc_Ext_Accepted_Run()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('accepted');
        Buffer.Data.CreateOutStream(Out);
        Report.Run(Report::"NB PR Proc", false);
        Check(Log.Take(), '0[];1[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50165 "NB PR 14 Proc_Ext_BoolVersio"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Proc_Ext_BoolVersion_Run()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('bool-version');
        Buffer.Data.CreateOutStream(Out);
        // {"version":true}: BC 28.5 raises (standalone run of this app; PRVTests.Codeunit.al Matrix_M_version, cell bool, corpus PR 2623).
        asserterror Report.Run(Report::"NB PR Proc", false);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50166 "NB PR 15 Proc_Base_Accepted_R"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Proc_Base_Accepted_Run()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-accepted');
        Buffer.Data.CreateOutStream(Out);
        Report.Run(Report::"NB PR Proc Base", false);
        Check(Log.Take(), '0[];');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50167 "NB PR 16 Rdlc_Base_Unknown_St"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Rdlc_Base_Unknown_Statement()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"NB PR Rdlc", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50168 "NB PR 17 Rdlc_Base_Unknown_Us"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Rdlc_Base_Unknown_UsedResult()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('base-unknown');
        Buffer.Data.CreateOutStream(Out);
        Check(Format(Report.SaveAs(Report::"NB PR Rdlc", '', ReportFormat::Xml, Out)), Format(false));
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50169 "NB PR 18 Rdlc_Ext_Unknown_Sta"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Rdlc_Ext_Unknown_Statement()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"NB PR Rdlc Ext", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
codeunit 50170 "NB PR 19 Rdlc_Ext_Unknown_Use"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Rdlc_Ext_Unknown_UsedResult()
    var
        Log: Codeunit "NB PR Log";
        Buffer: Record "NB PR Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('unknown');
        Buffer.Data.CreateOutStream(Out);
        Check(Format(Report.SaveAs(Report::"NB PR Rdlc Ext", '', ReportFormat::Xml, Out)), Format(false));
    end;

    local procedure Check(Got: Text; Want: Text)
    var
        Lib: Codeunit "NB PR Lib";
    begin
        Lib.Check(Got, Want);
    end;
}
