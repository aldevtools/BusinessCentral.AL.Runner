codeunit 50130 "P Empty Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        O: Codeunit "P Obs";
        Glob: Record "P Row" temporary;

    local procedure InsVar(var V: Variant; NewId: Integer)
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        R.Init();
        R.Field(1).Value := NewId;
        R.Insert();
    end;

    local procedure InsRec(var Rec: Record "P Row" temporary; NewId: Integer)
    begin
        Rec.Id := NewId;
        Rec.Insert();
    end;

    local procedure CountVar(var V: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(R.Count());
    end;

    local procedure NeverUsed(): Variant
    var
        Tmp: Record "P Row" temporary;
    begin
        exit(Tmp);
    end;

    local procedure Emptied(): Variant
    var
        Tmp: Record "P Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.DeleteAll();
        exit(Tmp);
    end;

    local procedure OnlyRead(): Variant
    var
        Tmp: Record "P Row" temporary;
    begin
        if Tmp.IsEmpty() then;
        exit(Tmp);
    end;

    local procedure LoadFields(): Variant
    var
        Tmp: Record "P Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.SetLoadFields(Amount);
        exit(Tmp);
    end;

    local procedure GlobResult(): Variant
    begin
        exit(Glob);
    end;

    local procedure Seed(var Tmp: Record "P Row" temporary)
    begin
        Tmp.Id := 1;
        Tmp.Insert();
    end;

    local procedure HandBack(var V: Variant)
    var
        L: Variant;
    begin
        L := V;
        InsVar(L, 3);
    end;

    local procedure CalleeInserts(P: Variant): Text
    begin
        InsVar(P, 3);
        exit('P=' + O.N(P));
    end;

    // The Variant takes a record variable (its own empty table), then a by-value parameter inserts.
    [Test]
    procedure E01_ByValueInsert()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        O.Ins(V, 5);
        Error('V=' + O.N(V) + ' tmp=' + Format(Tmp.Count()));
    end;

    [Test]
    procedure E02_MoveThenByValueInsert()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        W := V;
        O.Ins(W, 5);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E03_VarInsert()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        InsVar(V, 5);
        Error('V=' + O.N(V) + ' var=' + Format(CountVar(V)));
    end;

    [Test]
    procedure E04_RefInsertHere()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        R: RecordRef;
        N: Integer;
    begin
        Seed(Tmp);
        V := Tmp;
        R.GetTable(V);
        R.Field(1).Value := 5;
        R.Insert();
        N := R.Count();
        Error('R=' + Format(N) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E05_MoveThenVarInsert()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        W := V;
        InsVar(W, 5);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E06_VarInsertThenMove()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
        T: Text;
    begin
        Seed(Tmp);
        V := Tmp;
        InsVar(V, 5);
        W := V;
        T := 'W=' + O.N(W);
        O.Ins(W, 6);
        Error(T + ' ins(W=' + O.N(W) + ',V=' + O.N(V) + ')');
    end;

    [Test]
    procedure E07_ReadThenMove()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
        C: Integer;
    begin
        Seed(Tmp);
        V := Tmp;
        C := CountVar(V);
        W := V;
        O.Ins(W, 5);
        Error('C=' + Format(C) + ' W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E08_ResultNeverUsed()
    var
        V: Variant;
        W: Variant;
    begin
        V := NeverUsed();
        W := V;
        O.Ins(W, 5);
        InsVar(W, 6);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E09_ResultEmptied()
    var
        V: Variant;
        W: Variant;
    begin
        V := Emptied();
        W := V;
        O.Ins(W, 5);
        InsVar(W, 6);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E10_ResultOnlyRead()
    var
        V: Variant;
        W: Variant;
    begin
        V := OnlyRead();
        W := V;
        O.Ins(W, 5);
        InsVar(W, 6);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E11_GlobalNeverUsed()
    var
        V: Variant;
    begin
        V := GlobResult();
        InsVar(V, 5);
        Error('V=' + O.N(V) + ' glob=' + Format(Glob.Count()));
    end;

    [Test]
    procedure E12_EmptyRecordArgument()
    var
        Tmp: Record "P Row" temporary;
        T: Text;
    begin
        T := CalleeInserts(Tmp);
        Error(T + ' tmp=' + Format(Tmp.Count()));
    end;

    [Test]
    procedure E13_VarParameterHandsBack()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        HandBack(V);
        Error('V=' + O.N(V));
    end;

    [Test]
    procedure E14_RecordParameterInserts()
    var
        Tmp: Record "P Row" temporary;
        V: Variant;
        W: Variant;
    begin
        Seed(Tmp);
        V := Tmp;
        W := V;
        InsRec(W, 5);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E15_LoadFields()
    var
        V: Variant;
        W: Variant;
    begin
        V := LoadFields();
        W := V;
        O.Ins(W, 5);
        Error('W=' + O.N(W) + ' V=' + O.N(V));
    end;

    [Test]
    procedure E16_ArrayNeverUsed()
    var
        A: array[2] of Variant;
        A2: array[2] of Variant;
    begin
        A[1] := NeverUsed();
        CopyArray(A2, A, 1);
        InsVar(A2[1], 5);
        Error('A2=' + O.N(A2[1]) + ' A=' + O.N(A[1]));
    end;
}
