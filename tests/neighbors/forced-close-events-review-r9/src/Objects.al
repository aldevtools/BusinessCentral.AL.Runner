// Cards with a part and no subscriber of their close events: no event is raised, and the caller still gets the row
// the card moved on to (corpus codeunit "GVR_Given Row Close", CardWithListPartWithoutSubscribers and
// CardWithCardPartWithoutSubscribers).
table 93590 "GQ Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

page 93591 "GQ Lines"
{
    PageType = ListPart;
    SourceTable = "GQ Row";
    layout { area(Content) { repeater(G) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}

page 93592 "GQ Box"
{
    PageType = CardPart;
    SourceTable = "GQ Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
}

page 93593 "GQ With Lines"
{
    PageType = Card;
    SourceTable = "GQ Row";
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "GQ Lines") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }
}

page 93594 "GQ With Box"
{
    PageType = Card;
    SourceTable = "GQ Row";
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Box; "GQ Box") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }
}

codeunit 93595 "GQ Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('H_Lines')]
    procedure QuietListPart_none_a()
    var
        Row: Record "GQ Row";
    begin
        Start(Row);
        if Page.RunModal(Page::"GQ With Lines", Row) <> Action::LookupCancel then
            Error('answer');
        Check(Row, 4);
    end;

    [Test]
    [HandlerFunctions('H_Box')]
    procedure QuietCardPart_none_a()
    var
        Row: Record "GQ Row";
    begin
        Start(Row);
        if Page.RunModal(Page::"GQ With Box", Row) <> Action::LookupCancel then
            Error('answer');
        Check(Row, 4);
    end;

    local procedure Start(var Row: Record "GQ Row")
    var
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 5 do begin
            Row.Id := I;
            Row.Insert();
        end;
        Row.Get(3);
    end;

    local procedure Check(var Row: Record "GQ Row"; Want: Integer)
    begin
        if Row.Id <> Want then
            Error('expected row %1 got %2', Want, Row.Id);
    end;

    [ModalPageHandler]
    procedure H_Lines(var P: TestPage "GQ With Lines")
    begin
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Box(var P: TestPage "GQ With Box")
    begin
        P.DelA.Invoke();
    end;
}
