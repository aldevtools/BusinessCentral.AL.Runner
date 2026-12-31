// Writes that end in an error inside a loop over the key of a -lookup FlowField.
codeunit 50113 "NFF Writes"
{
    Subtype = Test;

    [Test]
    procedure SignedLookup_KeyLoopRenameOfAnAutoIncrementKey()
    var
        H: Record "NFF Key Head";
        G: Record "NFF Key Head";
    begin
        SeedKeyLoop(H);
        G.Get(2);
        asserterror G.Rename(99);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfATextTooLong()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
        Long: Text;
    begin
        SeedTrigLoop(H);
        Long := 'ABCDEFGHIJKL';
        asserterror G.ModifyAll(Note, Long);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopRenameToATextTooLong()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
        Long: Text;
    begin
        SeedTrigLoop(H);
        Long := 'ABCDEFGHIJKL';
        G.Get('H2');
        asserterror G.Rename(Long);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopInsertOfALetterIntoANumberCode()
    var
        H: Record "NFF Num Head";
        G: Record "NFF Num Head";
    begin
        SeedNumLoop(H);
        G."Code" := 'A';
        asserterror G.Insert();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyOfALetterInANumberCode()
    var
        H: Record "NFF Num Head";
        G: Record "NFF Num Head";
    begin
        SeedNumLoop(H);
        G."Code" := 'A';
        asserterror G.Modify();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopRenameToALetterInANumberCode()
    var
        H: Record "NFF Num Head";
        G: Record "NFF Num Head";
    begin
        SeedNumLoop(H);
        G.Get('2');
        asserterror G.Rename('A');
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopErrorInOnInsert()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
    begin
        SeedTrigLoop(H);
        G."Code" := 'H4';
        G.Tag := 'INSERT';
        asserterror G.Insert(true);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopErrorInAModifySubscriber()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
    begin
        SeedTrigLoop(H);
        G.Get('H2');
        G.Tag := 'SUB';
        asserterror G.Modify(true);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopTestFieldInOnModify()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
    begin
        SeedTrigLoop(H);
        G.Get('H2');
        G.Tag := 'TESTFIELD';
        asserterror G.Modify(true);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopErrorInOwnOnModify()
    var
        H: Record "NFF Trig Head";
        G: Record "NFF Trig Head";
    begin
        SeedTrigLoop(H);
        G.Get('H2');
        G.Tag := 'ERROR';
        asserterror G.Modify(true);
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfThePrimaryKey()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
        L: Record "NFF Line";
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, 'H1', 10.5);
        AddLine(3, 'H2', 7);
        AddAutoHead('H1');
        AddAutoHead('H2');
        AddAutoHead('H3');
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        MoveFirstLine();
        asserterror G.ModifyAll("Code", 'X');
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    local procedure SeedKeyLoop(var H: Record "NFF Key Head")
    var
        G: Record "NFF Key Head";
        L: Record "NFF Line";
        i: Integer;
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, 'H1', 10.5);
        AddLine(3, 'H2', 7);
        for i := 1 to 3 do begin
            Clear(G);
            G."Code" := 'H' + Format(i);
            G.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        MoveFirstLine();
    end;

    local procedure SeedNumLoop(var H: Record "NFF Num Head")
    var
        G: Record "NFF Num Head";
        L: Record "NFF Line";
        i: Integer;
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, '1', 10.5);
        AddLine(3, '2', 7);
        for i := 1 to 3 do begin
            G."Code" := Format(i);
            G.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        MoveFirstLine();
    end;

    local procedure SeedTrigLoop(var H: Record "NFF Trig Head")
    var
        G: Record "NFF Trig Head";
        L: Record "NFF Line";
        i: Integer;
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, 'H1', 10.5);
        AddLine(3, 'H2', 7);
        for i := 1 to 3 do begin
            G."Code" := 'H' + Format(i);
            G.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        MoveFirstLine();
    end;

    // The looked up value of the loop's first row moves.
    local procedure MoveFirstLine()
    var
        L: Record "NFF Line";
    begin
        L.Get(1);
        L.Amt := 1;
        L.Modify();
        Commit();
    end;

    local procedure AddLine(Id: Integer; Owner: Code[10]; Amt: Decimal)
    var
        L: Record "NFF Line";
    begin
        L.Id := Id;
        L.Owner := Owner;
        L.Amt := Amt;
        L.Insert();
    end;

    local procedure AddAutoHead(HeadCode: Code[10])
    var
        G: Record "NFF Auto Head";
    begin
        G."Code" := HeadCode;
        G.Insert();
    end;

    local procedure Assert(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
