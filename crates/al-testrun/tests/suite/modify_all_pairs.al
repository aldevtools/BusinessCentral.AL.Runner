table 50480 "MAP Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Field One"; Text[10]) { }
        field(3; "Field Two"; Integer) { }
        field(4; "Field Three"; Decimal) { }
        field(5; Flag; Boolean) { }
        field(6; Extra; Integer) { }
        field(7; Extra2; Integer) { }
        field(8; Total; Integer) { FieldClass = FlowField; CalcFormula = count("MAP Row"); }
    }
    keys { key(PK; "No.") { } }

    trigger OnModify()
    var
        Log: Codeunit "MAP Log";
    begin
        Log.Add('M' + Format(Rec."No.") + ':' + Rec."Field One" + '/' + Format(Rec."Field Two") + '/' + Format(xRec."Field Two") + ' ');
    end;
}

codeunit 50481 "MAP Log"
{
    SingleInstance = true;
    var
        Text: Text;

    procedure Add(T: Text)
    begin
        Text += T;
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;
}

codeunit 50482 "MAP Subscribers"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"MAP Row", OnBeforeModifyEvent, '', false, false)]
    local procedure Before(var Rec: Record "MAP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "MAP Log";
    begin
        Log.Add('B' + Format(Rec."No.") + Format(RunTrigger) + ' ');
    end;

    [EventSubscriber(ObjectType::Table, Database::"MAP Row", OnAfterModifyEvent, '', false, false)]
    local procedure After(var Rec: Record "MAP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "MAP Log";
    begin
        Log.Add('A' + Format(Rec."No.") + Format(RunTrigger) + ' ');
    end;
}

codeunit 50480 "MAP Tests"
{
    Subtype = Test;

    local procedure Setup()
    var
        R: Record "MAP Row";
        Log: Codeunit "MAP Log";
    begin
        R.DeleteAll();
        R."No." := 1; R."Field One" := 'R1'; R."Field Two" := 1; R."Field Three" := 1.1; R.Insert();
        R."No." := 2; R."Field One" := 'R2'; R."Field Two" := 2; R."Field Three" := 2.2; R.Insert();
        Log.Take();
    end;

    local procedure Expect(Expected: Text)
    var
        R: Record "MAP Row";
        Log: Codeunit "MAP Log";
        Actual: Text;
    begin
        Actual := Log.Take() + '|';
        if R.FindSet() then
            repeat
                Actual += Format(R."No.") + '=' + R."Field One" + '/' + Format(R."Field Two") + '/' + Format(R."Field Three", 0, 9) + '/' + Format(R.Flag) + ';';
            until R.Next() = 0;
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    [Test]
    procedure TwoPairsTrigger()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.ModifyAll("Field One", 'A', "Field Two", 10, true);
        Expect('M1:A/10/10 M2:A/10/10 |1=A/10/1.1/No;2=A/10/2.2/No;');
    end;

    [Test]
    procedure TwoPairsFalseAndNone()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.ModifyAll("Field One", 'B', "Field Two", 20, false);
        R.ModifyAll(R."Field One", 'C', R."Field Two", 30);
        Expect('|1=C/30/1.1/No;2=C/30/2.2/No;');
    end;

    [Test]
    procedure ThreePairsFiltered()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.SetRange("Field Two", 1, 2);
        R.ModifyAll("Field One", 'H', "Field Two", 80, "Field Three", 8.5, true);
        Expect('M1:H/80/80 M2:H/80/80 |1=H/80/8.5/No;2=H/80/8.5/No;');
    end;

    [Test]
    procedure FivePairs()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.SetRange("No.", 2);
        R.ModifyAll("Field One", 'F', "Field Two", 5, "Field Three", 5.5, Extra, 4, Extra2, 2);
        Expect('|1=R1/1/1.1/No;2=F/5/5.5/No;');
    end;

    [Test]
    procedure Subscribers()
    var
        R: Record "MAP Row";
        S: Codeunit "MAP Subscribers";
    begin
        Setup();
        BindSubscription(S);
        R.ModifyAll("Field One", 'E', "Field Two", 50, true);
        R.ModifyAll("Field One", 'F', "Field Two", 60, false);
        Expect('B1Yes M1:E/50/50 A1Yes B2Yes M2:E/50/50 A2Yes B1No A1No B2No A2No |1=F/60/1.1/No;2=F/60/2.2/No;');
    end;

    [Test]
    procedure OnePairRunTriggerVariable()
    var
        R: Record "MAP Row";
        Run: Boolean;
    begin
        Setup();
        Run := true;
        R.ModifyAll("Field One", 'A', Run);
        Expect('M1:A/1/1 M2:A/2/2 |1=A/1/1.1/No;2=A/2/2.2/No;');
    end;

    [Test]
    procedure RefuseValueTooLong()
    var
        R: Record "MAP Row";
        Long: Text;
    begin
        Setup();
        Long := 'ABCDEFGHIJKLMNOP';
        R.ModifyAll("Field Two", 90, "Field One", Long, true);
    end;

    [Test]
    procedure RefusePrimaryKey()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.ModifyAll("Field One", 'A', "No.", 7);
    end;

    [Test]
    procedure RefuseSystemId()
    var
        R: Record "MAP Row";
        G: Guid;
    begin
        Setup();
        G := CreateGuid();
        R.ModifyAll("Field One", 'A', SystemId, G);
    end;

    [Test]
    procedure RefuseAudit()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.ModifyAll("Field One", 'A', SystemCreatedAt, CurrentDateTime());
    end;

    [Test]
    procedure ServedTemporary()
    var
        R: Record "MAP Row" temporary;
    begin
        R."No." := 1; R.Insert();
        R.ModifyAll("Field One", 'A', "Field Two", 1);
    end;

    [Test]
    procedure RefuseRecordRef()
    var
        Ref: RecordRef;
    begin
        Setup();
        Ref.Open(Database::"MAP Row");
        Ref.ModifyAll(2, 'A');
    end;

    [Test]
    procedure RefuseFlowField()
    var
        R: Record "MAP Row";
    begin
        R.ModifyAll("Field One", 'A', Total, 1);
    end;

    [Test]
    procedure ServedNoRow()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.SetRange("No.", 9);
        R.ModifyAll("Field One", 'A', "Field Two", 1);
    end;

    [Test]
    procedure ServedMarkedOnly()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.Get(1);
        R.Mark(true);
        R.MarkedOnly(true);
        R.ModifyAll("Field One", 'A', "Field Two", 1);
    end;

    [Test]
    procedure ServedHeldWithTrigger()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.SetRange("No.", 1);
        R.ModifyAll("Field One", 'R1', "Field Two", 1, true);
    end;

    [Test]
    procedure ServedHeldWithSubscriber()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.SetRange("No.", 1);
        R.ModifyAll("Field One", 'R1', "Field Two", 1);
    end;

    /// Corpus PR 2498, "LT MA Pairs Tests" X3: a Boolean last value of two pairs is a value, not RunTrigger.
    [Test]
    procedure ServedBoolean()
    var
        R: Record "MAP Row";
    begin
        Setup();
        R.ModifyAll("Field One", 'A', Flag, true);
        R.Get(2);
        if not R.Flag or (R."Field One" <> 'A') then
            Error('the second pair was not written');
    end;
}
