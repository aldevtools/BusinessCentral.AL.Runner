// Neighbors of review round 1 of the missing-object caller change (al-runner issue 9715, corpus probe PR 1716,
// tests/al-language/errors/MissingObjectCaller.al). Measured cells the change now serves: a helper codeunit that runs a
// missing page (Helper_All), the subscriber layout test -> Publisher.Raise -> event -> subscriber (Subscriber_Codeunit)
// and Query.SaveAsXml with the answer dropped from the test method, a helper and a nested procedure (Direct_Query,
// Helper_All, Nested_All). The neighbors: other argument forms of a measured layout (refused), direct Xmlport.Import
// and Xmlport.Export (main's answer), a business event publisher (main's answer), a nested call made by the OnRun of
// the test codeunit instead of a [Test] method (main's answer) and a query three procedures deep (refused, as on main).
// A test that asserts main's answer on a shape the change refuses is marked "main".

table 50131 "NMR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50132 "NMR Inner"
{
    procedure RunCodeunit(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    procedure RunPage(Id: Integer)
    begin
        Page.Run(Id);
    end;

    procedure RunCodeunitWithRecord(Id: Integer)
    var
        Row: Record "NMR Row";
    begin
        Codeunit.Run(Id, Row);
    end;

    procedure RunPageWithRecord(Id: Integer)
    var
        Row: Record "NMR Row";
    begin
        Page.Run(Id, Row);
    end;

    procedure RunReportWithRecord(Id: Integer)
    var
        Row: Record "NMR Row";
    begin
        Report.Run(Id, false, false, Row);
    end;

    procedure RunXmlPortWithArgs(Id: Integer)
    begin
        Xmlport.Run(Id, false, true);
    end;

    procedure ExportXmlPortWithRecordViaLocal(Id: Integer)
    begin
        LocalExportXmlPortWithRecord(Id);
    end;

    local procedure LocalExportXmlPortWithRecord(Id: Integer)
    var
        Row: Record "NMR Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        Xmlport.Export(Id, OutS, Row);
    end;

    procedure SaveQuery(Id: Integer)
    var
        Row: Record "NMR Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        Query.SaveAsXml(Id, OutS);
    end;
}

codeunit 50133 "NMR Outer"
{
    procedure RunCodeunit(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.RunCodeunit(Id);
    end;

    procedure RunCodeunitWithRecord(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.RunCodeunitWithRecord(Id);
    end;

    procedure RunPageWithRecord(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.RunPageWithRecord(Id);
    end;

    procedure RunReportWithRecord(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.RunReportWithRecord(Id);
    end;

    procedure RunXmlPortWithArgs(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.RunXmlPortWithArgs(Id);
    end;

    procedure SaveQuery(Id: Integer)
    var
        Inner: Codeunit "NMR Inner";
    begin
        Inner.SaveQuery(Id);
    end;
}

codeunit 50134 "NMR Top"
{
    procedure SaveQuery(Id: Integer)
    var
        Outer: Codeunit "NMR Outer";
    begin
        Outer.SaveQuery(Id);
    end;
}

codeunit 50135 "NMR Publisher"
{
    procedure Raise(Id: Integer)
    begin
        OnRunMissing(Id);
    end;

    procedure RaiseBusiness(Id: Integer)
    begin
        OnRunMissingBusiness(Id);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunMissing(Id: Integer)
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnRunMissingBusiness(Id: Integer)
    begin
    end;
}

codeunit 50136 "NMR Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMR Publisher", 'OnRunMissing', '', false, false)]
    local procedure RunMissingOnEvent(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMR Publisher", 'OnRunMissingBusiness', '', false, false)]
    local procedure RunMissingOnBusinessEvent(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;
}

codeunit 50137 "NMR Expect"
{
    procedure Caller(Kind: Text; Id: Integer; Caller: Text)
    var
        Prefix: Text;
    begin
        Prefix := StrSubstNo('You tried to invoke the %1 object with the ID %2 from the object %3. An object with that ID does not exist', Kind, Id, Caller);
        if StrPos(GetLastErrorText(), Prefix) <> 1 then
            Error('expected [%1...] but was [%2]', Prefix, GetLastErrorText());
    end;
}

// One test codeunit per test: a refused test stops the tests after it in its codeunit.
codeunit 50140 "NMR Subscriber_ProbeLayout"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_ProbeLayout()
    var
        Expect: Codeunit "NMR Expect";
        Publisher: Codeunit "NMR Publisher";
    begin
        // BC: the publisher (probe Subscriber_Codeunit names "MOC Publisher").
        asserterror Publisher.Raise(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMR Publisher');
    end;
}

codeunit 50141 "NMR Direct_Query"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Direct_Query()
    var
        Expect: Codeunit "NMR Expect";
        Row: Record "NMR Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        asserterror Query.SaveAsXml(99999999, OutS);
        Expect.Caller('Query', 99999999, 'Test Runner - Mgt');
    end;
}

codeunit 50142 "NMR Helper_Query"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Helper_Query()
    var
        Expect: Codeunit "NMR Expect";
        Inner: Codeunit "NMR Inner";
    begin
        asserterror Inner.SaveQuery(99999999);
        Expect.Caller('Query', 99999999, 'NMR Helper_Query');
    end;
}

codeunit 50143 "NMR Nested_Query"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Nested_Query()
    var
        Expect: Codeunit "NMR Expect";
        Outer: Codeunit "NMR Outer";
    begin
        asserterror Outer.SaveQuery(99999999);
        Expect.Caller('Query', 99999999, 'NMR Outer');
    end;
}

codeunit 50144 "NMR Subscriber_BusinessEvent"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_BusinessEvent()
    var
        Expect: Codeunit "NMR Expect";
        Publisher: Codeunit "NMR Publisher";
    begin
        asserterror Publisher.RaiseBusiness(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMR Subscriber_BusinessEvent');
    end;
}

codeunit 50145 "NMR Direct_XmlPortExport"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Direct_XmlPortExport()
    var
        Expect: Codeunit "NMR Expect";
        Row: Record "NMR Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        asserterror Xmlport.Export(99999999, OutS);
        Expect.Caller('XmlPort', 99999999, 'NMR Direct_XmlPortExport');
    end;
}

codeunit 50146 "NMR Direct_XmlPortImport"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Direct_XmlPortImport()
    var
        Expect: Codeunit "NMR Expect";
        Row: Record "NMR Row" temporary;
        InS: InStream;
    begin
        Row.Data.CreateInStream(InS);
        asserterror Xmlport.Import(99999999, InS);
        Expect.Caller('XmlPort', 99999999, 'NMR Direct_XmlPortImport');
    end;
}

codeunit 50147 "NMR Nested_CodeunitWithRecord"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Nested_CodeunitWithRecord()
    var
        Expect: Codeunit "NMR Expect";
        Outer: Codeunit "NMR Outer";
    begin
        // main
        asserterror Outer.RunCodeunitWithRecord(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMR Nested_CodeunitWithRecord');
    end;
}

codeunit 50148 "NMR Nested_PageWithRecord"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Nested_PageWithRecord()
    var
        Expect: Codeunit "NMR Expect";
        Outer: Codeunit "NMR Outer";
    begin
        // main
        asserterror Outer.RunPageWithRecord(99999999);
        Expect.Caller('Page', 99999999, 'Test Runner - Mgt');
    end;
}

codeunit 50149 "NMR Helper_PageWithRecord"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Helper_PageWithRecord()
    var
        Expect: Codeunit "NMR Expect";
        Inner: Codeunit "NMR Inner";
    begin
        // main
        asserterror Inner.RunPageWithRecord(99999999);
        Expect.Caller('Page', 99999999, 'Test Runner - Mgt');
    end;
}

codeunit 50150 "NMR Nested_ReportWithRecord"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Nested_ReportWithRecord()
    var
        Expect: Codeunit "NMR Expect";
        Outer: Codeunit "NMR Outer";
    begin
        // main
        asserterror Outer.RunReportWithRecord(99999999);
        Expect.Caller('Report', 99999999, 'NMR Nested_ReportWithRecord');
    end;
}

codeunit 50151 "NMR Nested_XmlPortWithArgs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Nested_XmlPortWithArgs()
    var
        Expect: Codeunit "NMR Expect";
        Outer: Codeunit "NMR Outer";
    begin
        // main
        asserterror Outer.RunXmlPortWithArgs(99999999);
        Expect.Caller('XmlPort', 99999999, 'NMR Nested_XmlPortWithArgs');
    end;
}

codeunit 50152 "NMR HelperLocal_ExportWithRec"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HelperLocal_ExportWithRec()
    var
        Expect: Codeunit "NMR Expect";
        Inner: Codeunit "NMR Inner";
    begin
        // main
        asserterror Inner.ExportXmlPortWithRecordViaLocal(99999999);
        Expect.Caller('XmlPort', 99999999, 'NMR HelperLocal_ExportWithRec');
    end;
}

codeunit 50153 "NMR Deep_Query"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Deep_Query()
    var
        Expect: Codeunit "NMR Expect";
        Top: Codeunit "NMR Top";
    begin
        // Not measured: refused on main and on head.
        asserterror Top.SaveQuery(99999999);
        Expect.Caller('Query', 99999999, 'NMR Outer');
    end;
}

codeunit 50138 "NMR OnRun Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        OnRunText: Text;

    // The nested call made by the OnRun of the test codeunit, not by a [Test] method: main's answer, the test codeunit.
    trigger OnRun()
    var
        Outer: Codeunit "NMR Outer";
    begin
        asserterror Outer.RunCodeunit(99999999);
        OnRunText := GetLastErrorText();
    end;

    [Test]
    procedure OnRun_Nested()
    var
        Prefix: Text;
    begin
        Prefix := 'You tried to invoke the CodeUnit object with the ID 99999999 from the object NMR OnRun Tests. An object with that ID does not exist';
        if StrPos(OnRunText, Prefix) <> 1 then
            Error('expected [%1...] but was [%2]', Prefix, OnRunText);
    end;
}
