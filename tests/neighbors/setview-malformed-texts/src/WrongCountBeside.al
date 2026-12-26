// A wrong number of directions beside something no cell has it with: main's error, and the record keeps its key, without a mark.
table 50305 "SVM Wrong Count Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Amount; Integer) { }
        field(3; Picture; Blob) { }
        field(4; Photo; Media) { }
        field(5; "Created At"; DateTime) { }
        field(6; Lines; Integer) { FieldClass = FlowField; CalcFormula = count("SVM Digits Row" where("Customer No." = field("Code"))); }
        field(7; "All Lines"; Integer) { FieldClass = FlowField; CalcFormula = count("SVM Digits Row"); }
        field(8; Note; Text[50]) { }
        field(10; Posted; Date) { }
        field(11; At; Time) { }
        field(9; "Row Filter"; Code[20]) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; "Code") { }
        key(ByAmount; Amount) { }
        key(ByNote; Note) { }
    }
}

codeunit 50306 "SVM Same_WrongCount"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TheCount: Label 'The number of ascending/descending specifications', Locked = true;

    local procedure KeepsItsKey(View: Text)
    var
        Row: Record "SVM Wrong Count Row";
    begin
        Row.SetCurrentKey(Note);
        asserterror Row.SetView(View);
        if StrPos(GetLastErrorText(), TheCount) <> 1 then
            Error('%1 raised [%2]', View, GetLastErrorText());
        if Row.GetView() <> 'VERSION(1) SORTING(Note)' then
            Error('%1 left [%2]', View, Row.GetView());
    end;

    [Test]
    procedure Blob()
    begin
        KeepsItsKey('SORTING(Picture) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure BlobAndInteger()
    begin
        KeepsItsKey('SORTING(Picture,Amount) ORDER(Ascending,Descending,Ascending)');
    end;

    [Test]
    procedure MediaField()
    begin
        KeepsItsKey('SORTING(Photo) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure FlowFilterField()
    begin
        KeepsItsKey('SORTING(Row Filter) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure FlowFieldOfATemporaryRecord()
    var
        TempRow: Record "SVM Wrong Count Row" temporary;
    begin
        TempRow.SetCurrentKey(Note);
        asserterror TempRow.SetView('SORTING(Lines) ORDER(Ascending,Descending)');
        if StrPos(GetLastErrorText(), TheCount) <> 1 then
            Error('raised [%1]', GetLastErrorText());
        if TempRow.GetView() <> 'VERSION(1) SORTING(Note)' then
            Error('left [%1]', TempRow.GetView());
    end;

    [Test]
    procedure FlowField()
    begin
        KeepsItsKey('SORTING(Lines) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure FlowFieldWithoutCondition()
    begin
        KeepsItsKey('SORTING(All Lines) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure SystemId()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(SystemId=CONST({00000000-0000-0000-0000-000000000001}))');
    end;

    [Test]
    procedure SystemIdInSorting()
    begin
        KeepsItsKey('SORTING(SystemId) ORDER(Ascending,Descending)');
    end;

    [Test]
    procedure SystemIdFilter()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(SystemId=FILTER({00000000-0000-0000-0000-000000000001}))');
    end;

    [Test]
    procedure DateTimeConst()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(Created At=CONST(2026-01-01T10:00:00Z))');
    end;

    [Test]
    procedure DateTimeConstBlank()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(Created At=CONST(''''))');
    end;

    [Test]
    procedure DateTimeConstShort()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(Created At=CONST(01/01/26 10:00))');
    end;

    [Test]
    procedure DateConstWithASign()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(Posted=CONST(01/01/26..01/31/26))');
    end;

    [Test]
    procedure DateConstBlank()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(Posted=CONST(''''))');
    end;

    [Test]
    procedure TimeConst()
    begin
        KeepsItsKey('SORTING(Amount) ORDER(Ascending,Descending) WHERE(At=CONST(''''))');
    end;

    [Test]
    procedure OneFieldTwice()
    begin
        KeepsItsKey('SORTING(Amount,Amount) ORDER(Ascending,Descending,Ascending)');
    end;
}
