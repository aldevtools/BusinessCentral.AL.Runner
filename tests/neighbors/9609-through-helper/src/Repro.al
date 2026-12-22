// al-runner issue 9609: the reporter's repro, unchanged (a helper procedure of another codeunit, whose routine index is past
// the subscriber codeunit's routine count).
table 91710 "PZV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Integer) { }
        field(3; Seen; Integer) { }
        field(4; Amount2; Integer)
        {
            trigger OnValidate()
            begin
            end;
        }
        field(5; Amount3; Integer)
        {
            trigger OnValidate()
            begin
            end;
        }
        field(6; Amount4; Integer)
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure Touch()
    begin
        Seen := xRec.Amount;
    end;

    procedure Touch2()
    begin
        Seen := xRec.Amount2;
    end;

    procedure Touch3()
    begin
        Seen := xRec.Amount3;
    end;

    procedure Touch4()
    begin
        Seen := xRec.Amount4;
    end;
}

codeunit 91711 "PZV Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"PZV Row", OnAfterValidateEvent, Amount, false, false)]
    local procedure OnAfterValidateAmount(var Rec: Record "PZV Row"; var xRec: Record "PZV Row"; CurrFieldNo: Integer)
    var
        Helper: Codeunit "PZV Helper";
    begin
        Helper.Run(Rec);
    end;
}

codeunit 91712 "PZV Helper"
{
    procedure P1() begin end;
    procedure P2() begin end;
    procedure P3() begin end;
    procedure P4() begin end;
    procedure P5() begin end;
    procedure P6() begin end;
    procedure P7() begin end;

    procedure Run(var R: Record "PZV Row")
    begin
        R.Touch();
    end;
}

codeunit 91713 "PZV Probe Tests"
{
    Subtype = Test;

    [Test]
    procedure ValidateThroughSubscriberAndOtherCodeunitHelper()
    var
        R: Record "PZV Row";
    begin
        R.Init();
        R.Id := 1;
        R.Amount := 3;
        R.Insert();
        R.Validate(Amount, 5);
        Error('MEASURED Amount=%1 Seen=%2', R.Amount, R.Seen);
    end;
}
