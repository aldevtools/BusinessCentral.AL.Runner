interface "R Source"
{
    procedure Values(): array[2] of Integer;
}

table 50301 "R Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50300 "R Provider" implements "R Source"
{
    var
        Ints: array[3] of Integer;

    procedure Seed()
    begin
        Ints[1] := 5;
        Ints[2] := 7;
        Ints[3] := 9;
    end;

    procedure GetInts(): array[3] of Integer
    begin
        exit(Ints);
    end;

    procedure GetIntsWith(N: Integer) Result: array[3] of Integer
    begin
        Result[2] := N;
    end;

    procedure GetTexts() Result: array[2] of Text[10]
    begin
        Result[1] := 'ab';
        Result[2] := 'cd';
    end;

    procedure GetGrid() Result: array[2, 3] of Integer
    begin
        Result[2, 3] := 23;
    end;

    procedure GetGuids() Result: array[2] of Guid
    begin
        Evaluate(Result[1], '{11111111-1111-1111-1111-111111111111}');
    end;

    procedure GetJson() Result: array[2] of JsonObject
    begin
    end;

    procedure GetRecs() Result: array[2] of Record "R Row"
    begin
    end;

    procedure Values() Result: array[2] of Integer
    begin
        Result[1] := 41;
        Result[2] := 42;
    end;
}

codeunit 50310 "R Tests"
{
    Subtype = Test;

    [Test]
    procedure MethodResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()[2] <> 7 then Error('method %1', P.GetInts()[2]);
    end;

    [Test]
    procedure GuidResult()
    var
        P: Codeunit "R Provider";
        G: Guid;
    begin
        Evaluate(G, '{11111111-1111-1111-1111-111111111111}');
        if P.GetGuids()[1] <> G then Error('guid');
    end;

}

codeunit 50311 "R Refused Tests"
{
    Subtype = Test;

    var
        Global: Codeunit "R Provider";

    local procedure LocalInts() Result: array[2] of Integer
    begin
        Result[1] := 1;
        Result[2] := 2;
    end;

    [Test]
    procedure LocalProcedureResult()
    begin
        if LocalInts()[2] <> 2 then Error('local %1', LocalInts()[2]);
    end;

    [Test]
    procedure InterfaceResult()
    var
        P: Codeunit "R Provider";
        S: Interface "R Source";
    begin
        S := P;
        if S.Values()[1] <> 41 then Error('interface %1', S.Values()[1]);
    end;

    [Test]
    procedure TextResult()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetTexts()[2] <> 'cd' then Error('text %1', P.GetTexts()[2]);
    end;

    [Test]
    procedure GridOneIndex()
    var
        P: Codeunit "R Provider";
    begin
        if Format(P.GetGrid()[2]) = '' then;
    end;

    [Test]
    procedure GridRowThenCell()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetGrid()[2][3] <> 23 then Error('grid');
    end;

    [Test]
    procedure RecordElementField()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetRecs()[1].Id <> 0 then Error('rec');
    end;

    [Test]
    procedure TextElementMethod()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetTexts()[2].ToUpper() <> 'CD' then Error('text');
    end;

    [Test]
    procedure JsonElementAdd()
    var
        P: Codeunit "R Provider";
    begin
        P.GetJson()[1].Add('a', 1);
    end;

    [Test]
    procedure TwoDimensionResult()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetGrid()[2, 3] <> 23 then Error('grid %1', P.GetGrid()[2, 3]);
    end;

    [Test]
    procedure ElementAssignLeavesProvider()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        P.GetInts()[2] := 99;
        if P.GetInts()[2] <> 7 then Error('provider changed %1', P.GetInts()[2]);
    end;

    [Test]
    procedure GlobalVariableReceiver()
    begin
        Global.Seed();
        if Global.GetInts()[2] <> 7 then Error('global');
    end;

    [Test]
    procedure ThisReceiver()
    begin
        Global.Seed();
        if this.Global.GetInts()[2] <> 7 then Error('this');
    end;

    [Test]
    procedure CallWithArgument()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetIntsWith(5)[2] <> 5 then Error('argument');
    end;

    [Test]
    procedure IntegerFirstElement()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()[1] <> 5 then Error('first');
    end;

    [Test]
    procedure GuidSecondElement()
    var
        P: Codeunit "R Provider";
        G: Guid;
    begin
        if P.GetGuids()[2] <> G then Error('second guid');
    end;

    [Test]
    procedure InArithmetic()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()[1] + P.GetInts()[3] <> 14 then Error('sum');
    end;

    [Test]
    procedure IndexFromVariable()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 3;
        if P.GetInts()[I] <> 9 then Error('variable index');
    end;

    [Test]
    procedure IndexOutOfRange()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 4;
        if P.GetInts()[I] = 0 then;
    end;
}
