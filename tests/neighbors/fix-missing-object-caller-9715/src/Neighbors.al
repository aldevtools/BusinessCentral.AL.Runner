// Neighbors of al-runner issue 9715: the missing-object error names the object of the frame below the calling frame, in
// the layouts corpus probe PR 1716 (tests/al-language/errors/MissingObjectCaller.al) measures. Pinned for a codeunit run
// by the second of two codeunit procedures (corpus AzErrorTexts.al:596); the report, page and xmlport in that shape, a
// call three procedures deep, a local procedure of the helper and a page run by a helper run through the assumption
// missing-object-caller-nested. A page opened at no try depth by a frame other than the test method, outside those
// layouts, refuses a read of the text (the tests assert main's answer, "Test Runner - Mgt"). Every other frame keeps
// main's answer.

codeunit 50100 "NMO Inner"
{
    procedure RunCodeunit(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    procedure RunReport(Id: Integer)
    begin
        Report.Run(Id);
    end;

    procedure RunPage(Id: Integer)
    begin
        Page.Run(Id);
    end;

    procedure RunXmlPort(Id: Integer)
    begin
        Xmlport.Run(Id);
    end;

    procedure RunTable(Id: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Id);
    end;

    procedure RunCodeunitViaLocal(Id: Integer)
    begin
        LocalRunCodeunit(Id);
    end;

    local procedure LocalRunCodeunit(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [TryFunction]
    procedure TryRunCodeunit(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    procedure RunReportModal(Id: Integer)
    begin
        Report.RunModal(Id);
    end;

    procedure RunPageModal(Id: Integer)
    begin
        Page.RunModal(Id);
    end;

    procedure CreateTask(Id: Integer)
    begin
        TaskScheduler.CreateTask(Id, 0);
    end;

    procedure ImportXmlPort(Id: Integer)
    var
        Blob: Record "NMO Blob" temporary;
        InS: InStream;
    begin
        Blob.Data.CreateInStream(InS);
        Xmlport.Import(Id, InS);
    end;

    procedure ExportXmlPortViaLocal(Id: Integer)
    begin
        LocalExportXmlPort(Id);
    end;

    local procedure LocalExportXmlPort(Id: Integer)
    var
        Blob: Record "NMO Blob" temporary;
        OutS: OutStream;
    begin
        Blob.Data.CreateOutStream(OutS);
        Xmlport.Export(Id, OutS);
    end;

    procedure RunReportViaLocal(Id: Integer)
    begin
        LocalRunReport(Id);
    end;

    local procedure LocalRunReport(Id: Integer)
    begin
        Report.Run(Id);
    end;
}

codeunit 50101 "NMO Outer"
{
    trigger OnRun()
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunCodeunit(99999999);
    end;

    procedure RunCodeunit(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunCodeunit(Id);
    end;

    procedure RunReport(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunReport(Id);
    end;

    procedure RunPage(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunPage(Id);
    end;

    procedure RunXmlPort(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunXmlPort(Id);
    end;

    procedure RunTable(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunTable(Id);
    end;

    procedure TryRunCodeunit(Id: Integer): Boolean
    var
        Inner: Codeunit "NMO Inner";
    begin
        exit(Inner.TryRunCodeunit(Id));
    end;

    procedure RaiseEvent(Id: Integer)
    var
        Publisher: Codeunit "NMO Publisher";
    begin
        Publisher.Raise(Id);
    end;

    procedure RunThroughInterface(Id: Integer)
    var
        Impl: Codeunit "NMO Impl";
        Runner: Interface "NMO Runner";
    begin
        Runner := Impl;
        Runner.RunMissing(Id);
    end;

    procedure InsertRow()
    var
        Row: Record "NMO Row";
    begin
        Row.Id := 1;
        Row.Insert(true);
    end;

    procedure RunOuterOnRun()
    begin
        Codeunit.Run(Codeunit::"NMO Run Inner");
    end;

    procedure RunReportModal(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunReportModal(Id);
    end;

    procedure RunPageModal(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunPageModal(Id);
    end;

    procedure CreateTask(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.CreateTask(Id);
    end;

    procedure ImportXmlPort(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.ImportXmlPort(Id);
    end;
}

codeunit 50102 "NMO Top"
{
    procedure RunCodeunit(Id: Integer)
    var
        Outer: Codeunit "NMO Outer";
    begin
        Outer.RunCodeunit(Id);
    end;

    procedure RunReport(Id: Integer)
    var
        Outer: Codeunit "NMO Outer";
    begin
        Outer.RunReport(Id);
    end;

    procedure RunPage(Id: Integer)
    var
        Outer: Codeunit "NMO Outer";
    begin
        Outer.RunPage(Id);
    end;
}

codeunit 50108 "NMO Deepest"
{
    procedure RunCodeunit(Id: Integer)
    var
        Top: Codeunit "NMO Top";
    begin
        Top.RunCodeunit(Id);
    end;
}

table 50109 "NMO Blob"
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

codeunit 50103 "NMO Publisher"
{
    procedure Raise(Id: Integer)
    begin
        OnRunMissing(Id);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunMissing(Id: Integer)
    begin
    end;
}

codeunit 50104 "NMO Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMO Publisher", 'OnRunMissing', '', false, false)]
    local procedure RunMissingOnEvent(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;
}

interface "NMO Runner"
{
    procedure RunMissing(Id: Integer);
}

codeunit 50105 "NMO Impl" implements "NMO Runner"
{
    procedure RunMissing(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;
}

table 50106 "NMO Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50107 "NMO Run Inner"
{
    trigger OnRun()
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunCodeunit(99999999);
    end;
}

codeunit 50110 "NMO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ExpectCaller(Kind: Text; Id: Integer; Caller: Text)
    var
        Prefix: Text;
    begin
        Prefix := StrSubstNo('You tried to invoke the %1 object with the ID %2 from the object %3. An object with that ID does not exist', Kind, Id, Caller);
        if StrPos(GetLastErrorText(), Prefix) <> 1 then
            Error('expected [%1...] but was [%2]', Prefix, GetLastErrorText());
    end;

    // ---- the new rule ----

    [Test]
    procedure Nested_Codeunit()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunCodeunit(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure Nested_Report()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunReport(99999999);
        ExpectCaller('Report', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure Nested_Page()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunPage(99999999);
        ExpectCaller('Page', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure Nested_XmlPort()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunXmlPort(99999999);
        ExpectCaller('XmlPort', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure Deep_Codeunit()
    var
        Top: Codeunit "NMO Top";
    begin
        asserterror Top.RunCodeunit(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure HelperLocal_Codeunit()
    var
        Inner: Codeunit "NMO Inner";
    begin
        asserterror Inner.RunCodeunitViaLocal(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Inner');
    end;

    [Test]
    procedure Deep_Report()
    var
        Top: Codeunit "NMO Top";
    begin
        asserterror Top.RunReport(99999999);
        ExpectCaller('Report', 99999999, 'NMO Outer');
    end;

    [Test]
    procedure HelperLocal_XmlPortExport()
    var
        Inner: Codeunit "NMO Inner";
    begin
        asserterror Inner.ExportXmlPortViaLocal(99999999);
        ExpectCaller('XmlPort', 99999999, 'NMO Inner');
    end;

    [Test]
    procedure Direct_XmlPort()
    begin
        asserterror Xmlport.Run(99999999);
        ExpectCaller('XmlPort', 99999999, 'Test Runner - Mgt');
    end;

    // ---- neighbors that keep main's answer ----

    [Test]
    procedure Direct_Codeunit()
    begin
        asserterror Codeunit.Run(99999999);
        ExpectCaller('CodeUnit', 99999999, 'Test Runner - Mgt');
    end;

    [Test]
    procedure Helper_Codeunit()
    var
        Inner: Codeunit "NMO Inner";
    begin
        asserterror Inner.RunCodeunit(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Helper_Page()
    var
        Inner: Codeunit "NMO Inner";
    begin
        asserterror Inner.RunPage(99999999);
        // BC: the test codeunit (probe Helper_All 'helper page'); main: Test Runner - Mgt.
        ExpectCaller('Page', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_Table()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunTable(99999999);
        ExpectCaller('Table', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_InTryFunction()
    var
        Outer: Codeunit "NMO Outer";
    begin
        if Outer.TryRunCodeunit(99999999) then
            Error('the try function returned true');
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_Subscriber()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RaiseEvent(99999999);
        // One frame more than probe Subscriber_Codeunit measures (test -> Outer -> Publisher -> event -> subscriber; the
        // probe has no Outer): main's answer, the test codeunit. The probe layout: review-r1 Subscriber_ProbeLayout.
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_Interface()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunThroughInterface(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_TableTrigger()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.InsertRow();
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_BelowOnRun()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunOuterOnRun();
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure OnRun_ThenHelper()
    begin
        asserterror Codeunit.Run(Codeunit::"NMO Outer");
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_ReportRunModal()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunReportModal(99999999);
        ExpectCaller('Report', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_PageRunModal()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.RunPageModal(99999999);
        ExpectCaller('Page', 99999999, 'Test Runner - Mgt');
    end;

    [Test]
    procedure Nested_CreateTask()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.CreateTask(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Nested_XmlPortImport()
    var
        Outer: Codeunit "NMO Outer";
    begin
        asserterror Outer.ImportXmlPort(99999999);
        ExpectCaller('XmlPort', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Deep_Page()
    var
        Top: Codeunit "NMO Top";
    begin
        asserterror Top.RunPage(99999999);
        ExpectCaller('Page', 99999999, 'Test Runner - Mgt');
    end;

    [Test]
    procedure Deeper_Codeunit()
    var
        Deepest: Codeunit "NMO Deepest";
    begin
        asserterror Deepest.RunCodeunit(99999999);
        ExpectCaller('CodeUnit', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure HelperLocal_Report()
    var
        Inner: Codeunit "NMO Inner";
    begin
        asserterror Inner.RunReportViaLocal(99999999);
        ExpectCaller('Report', 99999999, 'NMO Tests');
    end;

    [Test]
    procedure Local_ThenHelperPage()
    begin
        asserterror LocalRunPage(99999999);
        ExpectCaller('Page', 99999999, 'Test Runner - Mgt');
    end;

    local procedure LocalRunPage(Id: Integer)
    var
        Inner: Codeunit "NMO Inner";
    begin
        Inner.RunPage(Id);
    end;
}
