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

codeunit 50750 "MN Inner"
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

codeunit 50751 "MN Outer"
{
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

codeunit 50755 "MN Check"
{
    procedure Caller(Want: Text)
    var
        Got: Text;
    begin
        Got := GetLastErrorText();
        if (StrPos(Got, ' from the object ' + Want + '. An object') = 0) or (GetLastErrorCode() <> 'AL:MetadataNotFound') then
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
