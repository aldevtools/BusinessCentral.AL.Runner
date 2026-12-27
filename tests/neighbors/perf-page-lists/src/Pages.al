table 78620 "PL Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys { key(PK; K) { } }
}

page 78621 "PL Lines"
{
    PageType = ListPart;
    SourceTable = "PL Row";
    layout { area(content) { repeater(R) { field(K; Rec.K) { } field(Name; Rec.Name) { } } } }
}

page 78622 "PL Host"
{
    PageType = Card;
    SourceTable = "PL Row";
    layout { area(content) { field(K; Rec.K) { } field(Name; Rec.Name) { } part(Sub; "PL Lines") { } } }
}

codeunit 78623 "PL Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "PL Check";

    local procedure Seed()
    var
        Row: Record "PL Row";
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Name := 'one';
        Row.Insert();
    end;

    local procedure OpenAndClose()
    var
        Host: TestPage "PL Host";
    begin
        Host.OpenView();
        Host.Sub.First();
        Host.Close();
    end;

    local procedure ManyClosedPages()
    var
        I: Integer;
    begin
        for I := 1 to 200 do
            OpenAndClose();
    end;

    [Test]
    procedure CopyAfterManyClosedPages()
    var
        A: Record "PL Row";
        B: Record "PL Row";
    begin
        Seed();
        ManyClosedPages();
        A.Get(1);
        B := A;
        B.Validate(Name, 'two');
        Assert.Equal('two', B.Name);
    end;

    [Test]
    procedure HeldPageKeepsItsPartAfterManyClosedPages()
    var
        Host: TestPage "PL Host";
    begin
        Seed();
        Host.OpenView();
        ManyClosedPages();
        Host.Sub.First();
        Assert.Equal('one', Host.Sub.Name.Value());
        Host.Close();
        ManyClosedPages();
    end;

    [Test]
    procedure ReopenedPageVariableAfterManyClosedPages()
    var
        Host: TestPage "PL Host";
    begin
        Seed();
        Host.OpenView();
        Host.Close();
        ManyClosedPages();
        Host.OpenView();
        Host.Sub.First();
        Assert.Equal('one', Host.Sub.Name.Value());
        Host.Close();
    end;

    [Test]
    procedure ManyTrappedPages()
    var
        Host: TestPage "PL Host";
        Row: Record "PL Row";
        I: Integer;
    begin
        Seed();
        Row.Get(1);
        for I := 1 to 200 do begin
            Host.Trap();
            Page.Run(Page::"PL Host", Row);
            Host.Sub.First();
            Assert.Equal('one', Host.Sub.Name.Value());
            Host.Close();
        end;
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure PageVariableRunModalAfterManyClosedPages()
    var
        Row: Record "PL Row";
        Host: Page "PL Host";
    begin
        Seed();
        ManyClosedPages();
        Row.Get(1);
        Host.SetRecord(Row);
        Host.RunModal();
        Host.GetRecord(Row);
        Assert.Equal('one', Row.Name);
    end;

    [ModalPageHandler]
    procedure HostHandler(var Host: TestPage "PL Host")
    begin
        Host.OK().Invoke();
    end;
}

codeunit 78624 "PL Check"
{
    procedure Equal(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
