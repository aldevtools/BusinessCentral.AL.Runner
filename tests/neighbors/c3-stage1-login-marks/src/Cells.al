enum 52970 "C3N Kind"
{
    Extensible = false;
    value(0; Alpha) { Caption = 'Alpha'; }
    value(1; Beta) { Caption = 'Beta'; }
}

table 52970 "C3N Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Kind; Enum "C3N Kind") { }
        field(3; "On Date"; Date) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 52970 "C3N Card"
{
    PageType = Card;
    SourceTable = "C3N Row";
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { }
            field(KindCtl; Rec.Kind) { }
            field(OnDateCtl; Rec."On Date") { }
        }
    }
}

// Readers of the work date the login set (ADR-086 stage 1). A reader that takes the work date carries the login's
// marks; a parse, filter or SetValue whose text does not name the work date does not.
codeunit 52970 "C3N Tests"
{
    Subtype = Test;

    [Test]
    procedure WorkDateRead()
    begin
        if WorkDate() = 0D then
            Error('no work date');
    end;

    [Test]
    procedure WorkDateSetThenRead()
    begin
        WorkDate(DMY2Date(1, 2, 2030));
        if WorkDate() <> DMY2Date(1, 2, 2030) then
            Error('work date not set');
    end;

    [Test]
    procedure EvaluateFullDate()
    var
        D: Date;
    begin
        Evaluate(D, '2030-02-01');
        if D <> DMY2Date(1, 2, 2030) then
            Error('wrong date');
    end;

    [Test]
    procedure EvaluateWorkDateLetter()
    var
        D: Date;
    begin
        Evaluate(D, 'W');
        if D = 0D then
            Error('no date');
    end;

    [Test]
    procedure SetFilterFullDate()
    var
        R: Record "C3N Row";
    begin
        R.SetFilter("On Date", '2030-02-01');
        if R.FindFirst() then
            Error('a row');
    end;

    [Test]
    procedure SetFilterWorkDateLetter()
    var
        R: Record "C3N Row";
    begin
        R.SetFilter("On Date", 'W');
        if R.FindFirst() then
            Error('a row');
    end;

    [Test]
    procedure SetValueEnumControl()
    var
        R: Record "C3N Row";
        P: TestPage "C3N Card";
    begin
        R."No." := 'A';
        R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.KindCtl.SetValue('Beta');
        P.Close();
        R.Get('A');
        if R.Kind <> R.Kind::Beta then
            Error('kind not set');
    end;

    [Test]
    procedure SetValueDateControlWorkDateLetter()
    var
        R: Record "C3N Row";
        P: TestPage "C3N Card";
    begin
        R."No." := 'B';
        R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.OnDateCtl.SetValue('w');
        P.Close();
        R.Get('B');
        if R."On Date" = 0D then
            Error('date not set');
    end;
}
