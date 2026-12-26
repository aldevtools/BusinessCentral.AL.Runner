// The object the missing-object error names, and the number at its end: the layouts of corpus:"MOC Missing Caller Tests" and
// the calls of corpus:"LT P160 Emit Version", and the ones next to them. A layout whose text refuses is in a codeunit of its own.
table 50750 "MN Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50751 "MN Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50750 "MN Page"
{
    actions
    {
        area(Processing)
        {
            action(RunCodeunit)
            {
                trigger OnAction()
                begin
                    Codeunit.Run(99999999);
                end;
            }
            action(RunReport)
            {
                trigger OnAction()
                begin
                    Report.Run(99999999);
                end;
            }
            action(ViaProcedure)
            {
                trigger OnAction()
                begin
                    LocalRun();
                end;
            }
        }
    }

    local procedure LocalRun()
    begin
        Codeunit.Run(99999999);
    end;
}

page 50751 "MN Open Page"
{
    trigger OnOpenPage()
    begin
        Codeunit.Run(99999999);
    end;
}

report 50750 "MN Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Codeunit.Run(99999999);
    end;
}

report 50751 "MN Post Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPostReport()
    begin
        Codeunit.Run(99999999);
    end;
}

xmlport 50750 "MN XmlPort"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root) { }
    }

    trigger OnPreXmlPort()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50750 "MN Inner"
{
    [TryFunction]
    procedure TryReportModal(Id: Integer)
    begin
        Report.RunModal(Id);
    end;

    [TryFunction]
    procedure TryCodeunit(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure RunReportObsoleteViaLocal(Id: Integer)
    begin
        LocalReport(Id);
    end;

    procedure OpenTable(Id: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Id);
    end;

    procedure AddTable(Id: Integer)
    var
        Builder: FilterPageBuilder;
    begin
        Builder.AddTable('T', Id);
    end;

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

    procedure RunQuery(Id: Integer)
    var
        TempBlob: Record "MN Blob" temporary;
        OutS: OutStream;
    begin
        TempBlob.Data.CreateOutStream(OutS);
        Query.SaveAsXml(Id, OutS);
    end;

    procedure RunGuarded(Id: Integer): Boolean
    begin
        exit(Codeunit.Run(Id));
    end;

    procedure RunViaLocal(Id: Integer)
    begin
        LocalRun(Id);
    end;

    procedure RunReportViaLocal(Id: Integer)
    begin
        LocalReport(Id);
    end;

    local procedure LocalRun(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    local procedure LocalReport(Id: Integer)
    begin
        Report.Run(Id);
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure RunReportObsolete(Id: Integer)
    begin
        Report.Run(Id);
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure RunCodeunitObsolete(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [TryFunction]
    procedure TryReport(Id: Integer)
    begin
        Report.Run(Id);
    end;
}

page 50752 "MN Get Page"
{
    trigger OnAfterGetCurrRecord()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50751 "MN Outer"
{
    procedure TryReportModal(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.TryReportModal(Id);
    end;

    procedure TryCodeunit(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.TryCodeunit(Id);
    end;

    procedure RunCodeunit(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunCodeunit(Id);
    end;

    procedure RunReport(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunReport(Id);
    end;

    procedure RunPage(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunPage(Id);
    end;

    procedure RunXmlPort(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunXmlPort(Id);
    end;

    procedure RunQuery(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunQuery(Id);
    end;

    procedure RunGuarded(Id: Integer): Boolean
    var
        Inner: Codeunit "MN Inner";
    begin
        exit(Inner.RunGuarded(Id));
    end;

    procedure RunReportObsolete(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunReportObsolete(Id);
    end;

    procedure RunCodeunitObsolete(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunCodeunitObsolete(Id);
    end;

    procedure TryReport(Id: Integer)
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.TryReport(Id);
    end;
}

codeunit 50752 "MN Top"
{
    procedure RunCodeunitObsolete(Id: Integer)
    var
        Outer: Codeunit "MN Outer";
    begin
        Outer.RunCodeunitObsolete(Id);
    end;

    procedure RunCodeunit(Id: Integer)
    var
        Outer: Codeunit "MN Outer";
    begin
        Outer.RunCodeunit(Id);
    end;

    procedure RunReport(Id: Integer)
    var
        Outer: Codeunit "MN Outer";
    begin
        Outer.RunReport(Id);
    end;
}

codeunit 50753 "MN Publisher"
{
    procedure Raise(Id: Integer)
    begin
        OnRunIt(Id);
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure RaiseObsolete(Id: Integer)
    begin
        OnRunIt(Id);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunIt(Id: Integer)
    begin
    end;
}

codeunit 50754 "MN Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MN Publisher", 'OnRunIt', '', false, false)]
    local procedure RunOnEvent(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;
}

codeunit 50756 "MN Own Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"MN Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure RunOnInsert(var Rec: Record "MN Row")
    begin
        Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MN Tests", 'OnOwnEvent', '', false, false)]
    local procedure RunOnEvent(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MN N9", 'OnOwnEvent', '', false, false)]
    local procedure OpenOnEvent(Id: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Id);
    end;
}

codeunit 50755 "MN Check"
{
    procedure Caller(Want: Text)
    begin
        Named(Want);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then
            Error('%1', GetLastErrorCode());
    end;

    procedure FromAction(Want: Text)
    begin
        Named(Want);
        if GetLastErrorCode() <> 'TestWrapped:AL' then
            Error('%1', GetLastErrorCode());
    end;

    procedure Named(Want: Text)
    var
        Got: Text;
    begin
        Got := GetLastErrorText();
        if StrPos(Got, ' from the object ' + Want + '. An object') = 0 then
            Error('%1', Got);
    end;
}

codeunit 50760 "MN Tests"
{
    Subtype = Test;

    [Test]
    procedure Direct_Query()
    var
        Check: Codeunit "MN Check";
        TempBlob: Record "MN Blob" temporary;
        OutS: OutStream;
    begin
        TempBlob.Data.CreateOutStream(OutS);
        asserterror Query.SaveAsXml(99999999, OutS);
        Check.Caller('Test Runner - Mgt');
    end;

    [Test]
    procedure Direct_XmlPort()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror Xmlport.Run(99999999);
        Check.Caller('Test Runner - Mgt');
    end;

    [Test]
    procedure Direct_Table()
    var
        Check: Codeunit "MN Check";
        Ref: RecordRef;
    begin
        asserterror Ref.Open(99999999);
        Check.Caller('Test Runner - Mgt');
    end;

    [Test]
    procedure Helper_Codeunit()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunCodeunit(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Helper_Report()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunReport(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Helper_Page()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunPage(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Helper_XmlPort()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunXmlPort(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Helper_Query()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunQuery(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Nested_Codeunit()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunCodeunit(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_Report()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunReport(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_Page()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunPage(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_XmlPort()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunXmlPort(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_Query()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunQuery(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_CodeunitGuarded()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
        Ok: Boolean;
    begin
        asserterror Ok := Outer.RunGuarded(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Nested_CodeunitObsolete()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunCodeunitObsolete(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Deep_Codeunit()
    var
        Check: Codeunit "MN Check";
        Top: Codeunit "MN Top";
    begin
        asserterror Top.RunCodeunit(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure Deep_Report()
    var
        Check: Codeunit "MN Check";
        Top: Codeunit "MN Top";
    begin
        asserterror Top.RunReport(99999999);
        Check.Caller('MN Outer');
    end;

    [Test]
    procedure HelperLocal_Codeunit()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunViaLocal(99999999);
        Check.Caller('MN Inner');
    end;

    [Test]
    procedure Subscriber_Codeunit()
    var
        Check: Codeunit "MN Check";
        Publisher: Codeunit "MN Publisher";
    begin
        asserterror Publisher.Raise(99999999);
        Check.Caller('MN Publisher');
    end;

    [Test]
    procedure Helper_Table()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.OpenTable(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Helper_AddTable()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.AddTable(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure Local_Table()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror LocalOpen(99999999);
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure PageOpen_Codeunit()
    var
        Check: Codeunit "MN Check";
        CardPage: TestPage "MN Open Page";
    begin
        asserterror CardPage.OpenView();
        Check.Caller('MN Open Page');
    end;

    [Test]
    procedure PageAction_Codeunit()
    var
        Check: Codeunit "MN Check";
        CardPage: TestPage "MN Page";
    begin
        CardPage.OpenView();
        asserterror CardPage.RunCodeunit.Invoke();
        Check.FromAction('MN Page');
    end;

    [Test]
    procedure PreReport_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror Report.Run(Report::"MN Report");
        Check.Caller('MN Report');
    end;

    [Test]
    procedure PreXmlPort_Codeunit()
    var
        Check: Codeunit "MN Check";
        TempBlob: Record "MN Blob" temporary;
        OutS: OutStream;
    begin
        TempBlob.Data.CreateOutStream(OutS);
        asserterror Xmlport.Export(Xmlport::"MN XmlPort", OutS);
        Check.Caller('MN XmlPort');
    end;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure MessageHandler_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror Message('MN');
        Check.Caller('MN Tests');
    end;

    [Test]
    procedure OwnSubscriber_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror OnOwnEvent(99999999);
        Check.Caller('MN Tests');
    end;

    [MessageHandler]
    procedure RunHandler(Msg: Text[1024])
    begin
        Codeunit.Run(99999999);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOwnEvent(Id: Integer)
    begin
    end;

    local procedure LocalOpen(Id: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Id);
    end;
}

codeunit 50761 "MN N1"
{
    Subtype = Test;

    [Test]
    procedure Nested_ReportObsolete()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.RunReportObsolete(99999999);
        Check.Caller('MN Outer');
    end;
}

codeunit 50762 "MN N2"
{
    Subtype = Test;

    [Test]
    procedure Subscriber_RaiseObsolete()
    var
        Check: Codeunit "MN Check";
        Publisher: Codeunit "MN Publisher";
    begin
        asserterror Publisher.RaiseObsolete(99999999);
        Check.Caller('MN Publisher');
    end;
}

codeunit 50763 "MN N3"
{
    Subtype = Test;

    [Test]
    procedure HelperLocal_Report()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunReportViaLocal(99999999);
        Check.Caller('MN Inner');
    end;
}

codeunit 50764 "MN N4"
{
    Subtype = Test;

    [Test]
    procedure Nested_ReportTryFunction()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.TryReport(99999999);
        Check.Caller('MN Outer');
    end;
}

codeunit 50765 "MN N5"
{
    Subtype = Test;

    [Test]
    procedure PageAction_Report()
    var
        Check: Codeunit "MN Check";
        CardPage: TestPage "MN Page";
    begin
        CardPage.OpenView();
        asserterror CardPage.RunReport.Invoke();
        Check.FromAction('MN Page');
    end;
}

codeunit 50766 "MN N6"
{
    Subtype = Test;

    [Test]
    procedure PageAction_Procedure()
    var
        Check: Codeunit "MN Check";
        CardPage: TestPage "MN Page";
    begin
        CardPage.OpenView();
        asserterror CardPage.ViaProcedure.Invoke();
        Check.FromAction('MN Page');
    end;
}

codeunit 50767 "MN N7"
{
    Subtype = Test;

    [Test]
    procedure PostReport_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror Report.Run(Report::"MN Post Report");
        Check.Caller('MN Post Report');
    end;
}

codeunit 50768 "MN N8"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure ConfirmHandler_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror if Confirm('MN') then;
        Check.Caller('MN N8');
    end;

    [ConfirmHandler]
    procedure RunHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50769 "MN N9"
{
    Subtype = Test;

    [Test]
    procedure OwnSubscriber_Table()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror OnOwnEvent(99999999);
        Check.Caller('MN N9');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOwnEvent(Id: Integer)
    begin
    end;
}

codeunit 50770 "MN N10"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure HandlerHelper_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror Message('MN');
        Check.Caller('MN N10');
    end;

    [MessageHandler]
    procedure RunHandler(Msg: Text[1024])
    var
        Inner: Codeunit "MN Inner";
    begin
        Inner.RunCodeunit(99999999);
    end;
}

codeunit 50771 "MN N11"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure ConfirmHandlerLocal_Codeunit()
    var
        Check: Codeunit "MN Check";
    begin
        asserterror if Confirm('MN') then;
        Check.Caller('MN N11');
    end;

    [ConfirmHandler]
    procedure RunHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        LocalRun();
    end;

    local procedure LocalRun()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50772 "MN N12"
{
    Subtype = Test;

    [Test]
    procedure Nested_CodeunitTry()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.TryCodeunit(99999999);
        Check.Caller('MN Outer');
    end;
}

codeunit 50773 "MN N13"
{
    Subtype = Test;

    [Test]
    procedure PageAfterGet_Codeunit()
    var
        Check: Codeunit "MN Check";
        CardPage: TestPage "MN Get Page";
    begin
        asserterror CardPage.OpenView();
        Check.Named('MN Get Page');
    end;
}

codeunit 50774 "MN N14"
{
    Subtype = Test;

    [Test]
    procedure NestedLocal_ReportObsolete()
    var
        Check: Codeunit "MN Check";
        Inner: Codeunit "MN Inner";
    begin
        asserterror Inner.RunReportObsoleteViaLocal(99999999);
        Check.Caller('MN Inner');
    end;
}

codeunit 50775 "MN N15"
{
    Subtype = Test;

    [Test]
    procedure Deep_CodeunitObsolete()
    var
        Check: Codeunit "MN Check";
        Top: Codeunit "MN Top";
    begin
        asserterror Top.RunCodeunitObsolete(99999999);
        Check.Caller('MN Outer');
    end;
}

codeunit 50776 "MN N16"
{
    Subtype = Test;

    [Test]
    procedure TableEvent_Codeunit()
    var
        Check: Codeunit "MN Check";
        Row: Record "MN Row";
    begin
        asserterror Row.Insert();
        Check.Caller('MN Row');
    end;
}

codeunit 50777 "MN N17"
{
    Subtype = Test;

    [Test]
    procedure Nested_ReportRunModalTry()
    var
        Check: Codeunit "MN Check";
        Outer: Codeunit "MN Outer";
    begin
        asserterror Outer.TryReportModal(99999999);
        Check.Caller('MN Outer');
    end;
}

codeunit 50778 "MN N18"
{
    Subtype = Test;

    [Test]
    procedure PageAfterGet_Code()
    var
        CardPage: TestPage "MN Get Page";
    begin
        asserterror CardPage.OpenView();
        if GetLastErrorCode() <> 'AL:TargetInvocation' then
            Error('%1', GetLastErrorCode());
    end;
}
