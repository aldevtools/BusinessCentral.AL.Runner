// The shapes next to the one al-runner issue 8771 refuses (`Codeunit::<id>`, `Database::<id>`, `Page::<id>` as the publisher
// of an event subscriber, beside the object type of the same kind). Each shape here keeps main's answer: the publisher by
// bare id and by name, the same scoped-id form for the object types no case measures, a mismatched pair, a quoted word on either side and `::<id>` outside
// an attribute.

codeunit 78620 "NPI Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnByBareId(var Hits: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnByName(var Hits: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnQuotedType(var Hits: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnQuotedWord(var Hits: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnMismatch(var Hits: Text)
    begin
    end;
}

table 78621 "NPI Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Hits; Text[50]) { }
    }
}

report 78622 "NPI Report"
{
    ProcessingOnly = true;

    [IntegrationEvent(false, false)]
    procedure OnReportEvent(var Hits: Text)
    begin
    end;

    procedure Raise() Hits: Text
    begin
        OnReportEvent(Hits);
    end;
}

xmlport 78623 "NPI XmlPort"
{
    schema
    {
        textelement(root) { }
    }

    [IntegrationEvent(false, false)]
    procedure OnXmlPortEvent(var Hits: Text)
    begin
    end;

    procedure Raise() Hits: Text
    begin
        OnXmlPortEvent(Hits);
    end;
}

page 78624 "NPI Card"
{
    PageType = Card;
    SourceTable = "NPI Row";
}

codeunit 78627 "NPI Log"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Add(Hit: Text)
    begin
        Seen += Hit;
    end;

    procedure Hits(): Text
    begin
        exit(Seen);
    end;
}

codeunit 78625 "NPI Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, 78620, 'OnByBareId', '', false, false)]
    local procedure CodeunitBareId(var Hits: Text)
    begin
        Hits += 'bare';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NPI Publisher", 'OnByName', '', false, false)]
    local procedure CodeunitName(var Hits: Text)
    begin
        Hits += 'name';
    end;

    [EventSubscriber(ObjectType::Codeunit, "Codeunit"::78620, 'OnQuotedWord', '', false, false)]
    local procedure QuotedPublisherWord(var Hits: Text)
    begin
        Hits += 'publisher';
    end;

    [EventSubscriber(ObjectType::"Codeunit", Codeunit::78620, 'OnQuotedType', '', false, false)]
    local procedure QuotedObjectType(var Hits: Text)
    begin
        Hits += 'type';
    end;

    [EventSubscriber(ObjectType::Codeunit, Page::78620, 'OnMismatch', '', false, false)]
    local procedure Mismatch(var Hits: Text)
    begin
        Hits += 'mismatch';
    end;

    [EventSubscriber(ObjectType::Table, 78621, 'OnBeforeInsertEvent', '', false, false)]
    local procedure TableBareId(var Rec: Record "NPI Row"; RunTrigger: Boolean)
    begin
        Rec.Hits += 'bare';
    end;

    [EventSubscriber(ObjectType::Table, Database::"NPI Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure TableName(var Rec: Record "NPI Row"; var xRec: Record "NPI Row"; RunTrigger: Boolean)
    begin
        Rec.Hits += 'name';
    end;

    [EventSubscriber(ObjectType::Page, 78624, 'OnOpenPageEvent', '', false, false)]
    local procedure PageBareId(var Rec: Record "NPI Row")
    var
        Log: Codeunit "NPI Log";
    begin
        Log.Add('bare');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NPI Card", 'OnClosePageEvent', '', false, false)]
    local procedure PageName(var Rec: Record "NPI Row")
    var
        Log: Codeunit "NPI Log";
    begin
        Log.Add('name');
    end;

    [EventSubscriber(ObjectType::Report, Report::78622, 'OnReportEvent', '', false, false)]
    local procedure ReportScopedId(var Hits: Text)
    begin
        Hits += 'scoped';
    end;

    [EventSubscriber(ObjectType::XmlPort, XmlPort::78623, 'OnXmlPortEvent', '', false, false)]
    local procedure XmlPortScopedId(var Hits: Text)
    begin
        Hits += 'scoped';
    end;
}

codeunit 78626 "NPI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CodeunitByBareId()
    var
        Publisher: Codeunit "NPI Publisher";
        Hits: Text;
    begin
        Publisher.OnByBareId(Hits);
        Expect('bare', Hits);
    end;

    [Test]
    procedure CodeunitByName()
    var
        Publisher: Codeunit "NPI Publisher";
        Hits: Text;
    begin
        Publisher.OnByName(Hits);
        Expect('name', Hits);
    end;

    [Test]
    procedure CodeunitMismatchedPair()
    var
        Publisher: Codeunit "NPI Publisher";
        Hits: Text;
    begin
        Publisher.OnMismatch(Hits);
        Expect('mismatch', Hits);
    end;

    [Test]
    procedure CodeunitQuotedObjectType()
    var
        Publisher: Codeunit "NPI Publisher";
        Hits: Text;
    begin
        Publisher.OnQuotedType(Hits);
        Expect('type', Hits);
    end;

    [Test]
    procedure TableByBareId()
    var
        Row: Record "NPI Row";
    begin
        Row.Id := 1;
        Row.Insert();
        Expect('bare', Row.Hits);
    end;

    [Test]
    procedure TableByName()
    var
        Row: Record "NPI Row";
    begin
        Row.Id := 2;
        Row.Insert();
        Row.Modify();
        Expect('barename', Row.Hits);
    end;

    [Test]
    procedure PageByBareIdAndName()
    var
        Log: Codeunit "NPI Log";
        Card: TestPage "NPI Card";
    begin
        Card.OpenView();
        Card.Close();
        Expect('barename', Log.Hits());
    end;

    [Test]
    procedure ReportByScopedId()
    var
        Rep: Report "NPI Report";
    begin
        Expect('scoped', Rep.Raise());
    end;

    [Test]
    procedure XmlPortByScopedId()
    var
        Port: XmlPort "NPI XmlPort";
    begin
        Expect('scoped', Port.Raise());
    end;

    [Test]
    procedure ScopedIdInAProcedureBody()
    var
        TableId: Integer;
    begin
        TableId := Database::78621;
        Expect('78621', Format(TableId));
    end;

    // Last: main refuses this shape, and the tests after a refused one are flagged.
    [Test]
    procedure CodeunitQuotedPublisherWord()
    var
        Publisher: Codeunit "NPI Publisher";
        Hits: Text;
    begin
        Publisher.OnQuotedWord(Hits);
        Expect('publisher', Hits);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
