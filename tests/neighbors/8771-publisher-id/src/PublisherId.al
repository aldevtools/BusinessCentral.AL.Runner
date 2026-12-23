// The shapes next to the one al-runner issue 8771 refuses (`Codeunit::<id>`, `Database::<id>`, `Page::<id>` as the publisher
// of an event subscriber, beside the object type of the same kind). Each shape here keeps main's answer: the publisher by
// bare id and by name, the same scoped-id form for the object types no case measures, a mismatched pair and `::<id>` outside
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

    [IntegrationEvent(false, false)]
    procedure OnPageEvent(var Hits: Text)
    begin
    end;

    procedure Raise() Hits: Text
    begin
        OnPageEvent(Hits);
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

    [EventSubscriber(ObjectType::Page, 78624, 'OnPageEvent', '', false, false)]
    local procedure PageBareId(var Hits: Text)
    begin
        Hits += 'bare';
    end;

    [EventSubscriber(ObjectType::Page, Page::"NPI Card", 'OnPageEvent', '', false, false)]
    local procedure PageName(var Hits: Text)
    begin
        Hits += 'name';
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
        Card: Page "NPI Card";
        Hits: Text;
    begin
        Hits := Card.Raise();
        if (Hits <> 'barename') and (Hits <> 'namebare') then
            Error('got %1', Hits);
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

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
