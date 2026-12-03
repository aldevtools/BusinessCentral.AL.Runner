// Neighbors of al-runner issue 9609: the helper procedure's codeunit and routine index around the subscriber's, on a field
// with its own OnValidate trigger (`ValidateEvent::field_measured`).
codeunit 91714 "PZV Subscriber Wide"
{
    [EventSubscriber(ObjectType::Table, Database::"PZV Row", OnAfterValidateEvent, Amount2, false, false)]
    local procedure OnAfterValidateAmount2(var Rec: Record "PZV Row"; var xRec: Record "PZV Row"; CurrFieldNo: Integer)
    var
        Helper: Codeunit "PZV Helper Wide";
    begin
        Helper.Run(Rec, xRec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"PZV Row", OnAfterValidateEvent, Amount3, false, false)]
    local procedure OnAfterValidateAmount3(var Rec: Record "PZV Row"; var xRec: Record "PZV Row"; CurrFieldNo: Integer)
    var
        Helper: Codeunit "PZV Helper Narrow";
    begin
        Helper.Run(Rec, xRec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"PZV Row", OnAfterValidateEvent, Amount4, false, false)]
    local procedure OnAfterValidateAmount4(var Rec: Record "PZV Row"; var xRec: Record "PZV Row"; CurrFieldNo: Integer)
    begin
        OwnHelper(Rec, xRec);
    end;

    local procedure OwnHelper(var Line: Record "PZV Row"; var xLine: Record "PZV Row")
    begin
        Line.Touch4();
    end;
}

// The helper's routine index is past the subscriber codeunit's routine count.
codeunit 91715 "PZV Helper Wide"
{
    procedure P1() begin end;
    procedure P2() begin end;
    procedure P3() begin end;
    procedure P4() begin end;
    procedure P5() begin end;
    procedure P6() begin end;
    procedure P7() begin end;
    procedure P8() begin end;

    procedure Run(var Line: Record "PZV Row"; var xLine: Record "PZV Row")
    begin
        Line.Touch2();
    end;
}

// The helper's routine index is within the subscriber codeunit's routine count.
codeunit 91716 "PZV Helper Narrow"
{
    procedure Run(var Line: Record "PZV Row"; var xLine: Record "PZV Row")
    begin
        Line.Touch3();
    end;
}

codeunit 91717 "PZV Neighbor Wide Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherCodeunitHelperIndexPastSubscriberRoutines()
    var
        R: Record "PZV Row";
    begin
        R.Init();
        R.Id := 2;
        R.Amount2 := 3;
        R.Insert();
        R.Validate(Amount2, 5);
        Error('MEASURED Amount2=%1 Seen=%2', R.Amount2, R.Seen);
    end;
}

codeunit 91718 "PZV Neighbor Narrow Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherCodeunitHelperIndexWithinSubscriberRoutines()
    var
        R: Record "PZV Row";
    begin
        R.Init();
        R.Id := 3;
        R.Amount3 := 3;
        R.Insert();
        R.Validate(Amount3, 5);
        Error('MEASURED Amount3=%1 Seen=%2', R.Amount3, R.Seen);
    end;
}

codeunit 91719 "PZV Neighbor Own Tests"
{
    Subtype = Test;

    [Test]
    procedure OwnCodeunitHelper()
    var
        R: Record "PZV Row";
    begin
        R.Init();
        R.Id := 4;
        R.Amount4 := 3;
        R.Insert();
        R.Validate(Amount4, 5);
        // The route of assumption `xrec-table-proc-routes`: the Validate's xRec.
        if R.Seen <> 3 then
            Error('MEASURED Amount4=%1 Seen=%2', R.Amount4, R.Seen);
    end;
}
