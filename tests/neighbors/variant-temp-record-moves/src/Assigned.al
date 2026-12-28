codeunit 50140 "P Ev"
{
    [IntegrationEvent(false, false)]
    procedure OnByValue(P: Variant; var T: Text)
    begin
    end;
}

codeunit 50141 "P Ev Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"P Ev", OnByValue, '', false, false)]
    local procedure Handle(P: Variant; var T: Text)
    var
        O: Codeunit "P Obs";
    begin
        T += 'sub=' + O.N(P);
        O.Ins(P, 31);
        T += ' ins=' + O.N(P);
    end;
}

codeunit 50142 "P Assigned Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        O: Codeunit "P Obs";
        B: Codeunit "P Builder";
        E: Codeunit "P Ev";

    local procedure InsVar(var V: Variant; NewId: Integer)
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        R.Init();
        R.Field(1).Value := NewId;
        R.Insert();
    end;

    local procedure CountVar(var V: Variant): Text
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(Format(R.Count()));
    end;

    local procedure Seed(var Tmp: Record "P Row" temporary)
    begin
        Tmp.Id := 1;
        Tmp.Insert();
    end;

    local procedure Assigned(): Variant
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        InsVar(V, 5);
        exit(V);
    end;

    local procedure PassRec(var Rec: Record "P Row" temporary): Text
    begin
        Rec.Id := 7;
        Rec.Insert();
        exit('here=' + Format(Rec.Count()) + ' passed=' + O.N(Rec));
    end;

    local procedure ArrVar(P: array[2] of Variant): Text
    begin
        exit(CountVar(P[1]));
    end;

    [Test]
    procedure F01_EventByValue_FromResult()
    var
        V: Variant;
        T: Text;
    begin
        V := B.Build(3);
        E.OnByValue(V, T);
        Error(T + ' V=' + O.N(V));
    end;

    [Test]
    procedure F02_EventByValue_FromRecord()
    var
        Tmp: Record "P Row" temporary;
        T: Text;
    begin
        Seed(Tmp);
        E.OnByValue(Tmp, T);
        Error(T + ' tmp=' + Format(Tmp.Count()));
    end;

    [Test]
    procedure F03_AssignedInsertedThenMoved()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        InsVar(V, 5);
        W := V;
        Error('V=' + CountVar(V) + ' W=' + CountVar(W));
    end;

    [Test]
    procedure F04_AssignedMovedThenInserted()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
        T: Text;
    begin
        Seed(Tmp);
        V := Tmp;
        W := V;
        InsVar(V, 5);
        T := 'V=' + CountVar(V) + ' W=' + CountVar(W);
        InsVar(W, 6);
        InsVar(W, 7);
        Error(T + ' then V=' + CountVar(V) + ' W=' + CountVar(W));
    end;

    [Test]
    procedure F05_ResultOfAssigned()
    var
        V: Variant;
    begin
        V := Assigned();
        Error('V=' + CountVar(V) + ' byval=' + O.N(V));
    end;

    [Test]
    procedure F06_AssignedAsRecordThenVariantParameter()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        T: Text;
    begin
        V := Tmp;
        T := PassRec(V);
        Error(T + ' V=' + CountVar(V));
    end;

    [Test]
    procedure F07_AssignedFromResultRecord()
    var
        V: Variant;
        W: Variant;
        X: Variant;
        Tmp: Record "P Row" temporary;
    begin
        // A moved table taken into an assigned holder and back.
        V := Tmp;
        V := B.Build(3);
        W := V;
        X := W;
        Error('W=' + CountVar(W) + ' X=' + CountVar(X) + ' byval=' + O.N(X));
    end;

    [Test]
    procedure F08_AssignedInArrayByValue()
    var
        Tmp: Record "P Row" temporary;
        A: array[2] of Variant;
        A2: array[2] of Variant;
    begin
        A[1] := Tmp;
        InsVar(A[1], 5);
        CopyArray(A2, A, 1);
        Error('A=' + CountVar(A[1]) + ' callee=' + ArrVar(A) + ' copy=' + CountVar(A2[1]));
    end;

    [Test]
    procedure F09_EventByValue_FromAssigned()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        T: Text;
    begin
        V := Tmp;
        InsVar(V, 5);
        E.OnByValue(V, T);
        Error(T + ' V=' + CountVar(V));
    end;

    [Test]
    procedure F10_FieldsOfAssignedMoved()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
    begin
        Seed(Tmp);
        Tmp.SetRange(Id, 1, 9);
        V := Tmp;
        InsVar(V, 5);
        W := V;
        Error('V[' + O.One(V) + '] W[' + O.One(W) + ']');
    end;
}
