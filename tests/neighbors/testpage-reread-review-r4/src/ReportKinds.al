// Report runs in the modify code that no cell measures: Report.Run, a report variable, a bound request page handler.
// The edit is not saved before the action (main's answer). One table per kind: the walk reads all the code of a table.
table 50150 "R4 Run Rec"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    begin
        Report.Run(Report::"R4 Rep");
    end;
}

table 50151 "R4 Var Rec"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var
        Rep: Report "R4 Rep";
    begin
        Rep.RunModal();
    end;
}

table 50152 "R4 Bound Rec"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    begin
        Report.RunModal(Report::"R4 Rep");
    end;
}

page 50150 "R4 Run Card"
{
    PageType = Card;
    SourceTable = "R4 Run Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50151 "R4 Var Card"
{
    PageType = Card;
    SourceTable = "R4 Var Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50152 "R4 Bound Card"
{
    PageType = Card;
    SourceTable = "R4 Bound Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

codeunit 50150 "R4 Report Kind Tests"
{
    Subtype = Test;

    [Test]
    procedure StaticRun()
    var
        Row: Record "R4 Run Rec";
        P: TestPage "R4 Run Card";
        O: TestPage "R4 Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        O.Ping.Invoke();
        Row.Get(1);
        Error('vec=%1 stored=%2', P.ValidationErrorCount(), Row.Txt);
    end;

    [Test]
    procedure ReportVariable()
    var
        Row: Record "R4 Var Rec";
        P: TestPage "R4 Var Card";
        O: TestPage "R4 Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        O.Ping.Invoke();
        Row.Get(1);
        Error('vec=%1 stored=%2', P.ValidationErrorCount(), Row.Txt);
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure BoundHandler()
    var
        Row: Record "R4 Bound Rec";
        P: TestPage "R4 Bound Card";
        O: TestPage "R4 Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        O.Ping.Invoke();
        Row.Get(1);
        Error('vec=%1 stored=%2', P.ValidationErrorCount(), Row.Txt);
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Request: TestRequestPage "R4 Rep")
    begin
    end;
}
