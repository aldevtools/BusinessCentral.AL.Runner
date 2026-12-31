// What must keep main's result: unsigned formulas, other signed methods, upper limits main answers.
codeunit 50111 "NFF Same"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Unsigned_MinMaxLookup()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(Low, High, Look);
        Assert('3 10.5 10.5', StrSubstNo('%1 %2 %3', H.Low, H.High, H.Look));
    end;

    [Test]
    procedure SignedSum_CalcFieldsFilterKey()
    var
        H: Record "NFF Head";
        T: Text;
    begin
        Seed(H);
        H.CalcFields(NTotal);
        T := Format(H.NTotal);
        H.SetFilter(NTotal, '<-10');
        T += ' ' + Format(H.Count());
        H.Reset();
        H.SetCurrentKey(NTotal);
        Assert('-13.5 1 H1,H2,H3,', T + ' ' + Rows(H));
    end;

    [Test]
    procedure SignedExist()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NExist);
        Assert('No', Format(H.NExist));
    end;

    [Test]
    procedure Lookup_FilterAndKey()
    var
        H: Record "NFF Head";
        T: Text;
    begin
        Seed(H);
        H.SetFilter(Look, '>10');
        T := Rows(H);
        H.Reset();
        H.SetCurrentKey(Look);
        Assert('H1, H3,H2,H1,', T + ' ' + Rows(H));
    end;

    [Test]
    procedure Lookup_KeyBufferBeforeCalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(Look);
        H.FindLast();
        Assert('10.5', Format(H.Look));
    end;

    [Test]
    procedure Lookup_TemporaryRecord()
    var
        H: Record "NFF Head";
        X: Record "NFF Head" temporary;
    begin
        Seed(H);
        X."Code" := 'H1';
        X.Insert();
        X.CalcFields(Look);
        Assert('10.5', Format(X.Look));
    end;

    [Test]
    procedure Lookup_Query()
    var
        H: Record "NFF Head";
        Q: Query "NFF Look";
    begin
        Seed(H);
        Q.Open();
        Q.Read();
        Assert('10.5', Format(Q.V));
    end;

    [Test]
    procedure UpperLimit_Range()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(UpTo);
        Assert('13.5', Format(H.UpTo));
    end;

    [Test]
    procedure UpperLimit_NotSet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(UpTo);
        Assert('20.5', Format(H.UpTo));
    end;

    [Test]
    procedure UpperLimit_OneValue()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260210D);
        H.CalcFields(UpTo);
        Assert('13.5', Format(H.UpTo));
    end;

    [Test]
    procedure UpperLimit_OpenEnd()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(DateF, '%1..', 20260210D);
        asserterror H.CalcFields(UpTo);
        Assert('DB:NotIntervalFilter', GetLastErrorCode());
    end;

    [Test]
    procedure UpperLimit_FilterReader()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.SetFilter(UpTo, '>1');
        Assert('3', Format(H.Count()));
    end;

    [Test]
    procedure FilterOfDate_SameType()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(InRange);
        Assert('13.5', Format(H.InRange));
    end;

    [Test]
    procedure ValidateSignedLookup()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        asserterror H.Validate(NLook, 5);
        Assert('The Calculation formula for the NLook FlowField in the NFF Head table must start with ''Sum(...''.', GetLastErrorText());
    end;

    [Test]
    procedure Lookup_KeyLoopMovesCurrentRow()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
        N: Integer;
        T: Text;
    begin
        Seed(H);
        H.SetCurrentKey(Look);
        H.FindSet();
        repeat
            N += 1;
            T += H."Code" + ',';
            if (N < 9) and (H."Code" = 'H2') then begin
                L.Get(3);
                L.Amt := 12;
                L.Modify();
            end;
        until (N > 9) or (H.Next() = 0);
        Assert('H3,H2,H1,H2,', T);
    end;

    [Test]
    procedure Lookup_KeyLoopReadsTheRowAgain()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        H.SetCurrentKey("Code");
        H.Get('H2');
        H.CalcFields(Look);
        H.SetCurrentKey(Look);
        Assert('0', Format(H.Next()));
    end;

    [Test]
    procedure Lookup_KeyLoopReadsTheRowAgainWithNext()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        H.SetCurrentKey("Code");
        H.Next(-1);
        H.Next();
        H.CalcFields(Look);
        H.SetCurrentKey(Look);
        Assert('0', Format(H.Next()));
    end;

    [Test]
    procedure Lookup_KeyLoopReadsTheRowAgainBySystemId()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        H.SetCurrentKey("Code");
        H.GetBySystemId(H.SystemId);
        H.CalcFields(Look);
        H.SetCurrentKey(Look);
        Assert('0', Format(H.Next()));
    end;

    [Test]
    procedure Lookup_KeyLoopValueOfTheRowTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        L.Get(3);
        L.Amt := -5;
        L.Modify();
        H.SetCurrentKey(Look);
        H.FindSet();
        asserterror Error('taken back');
        Assert('1H3', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopFailedModifyAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        G."Code" := 'ZZ';
        if G.Modify() then;
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopLockTableAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        G.LockTable();
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopRefusedModifyAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        G.Get('H3');
        G.SystemId := CreateGuid();
        asserterror G.Modify();
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopModifyAllOfSystemIdAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        asserterror G.ModifyAll(SystemId, CreateGuid());
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    // A bulk write over no row: a lookup without a sign keeps main's place.
    [Test]
    procedure Lookup_KeyLoopModifyAllOfNoRowAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7);
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopDeleteAllOfNoRowAfterAChange()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        G.SetRange("Code", 'ZZ');
        G.DeleteAll();
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    // The database events of the table are on, so the statement goes row by row: main's place as well.
    [Test]
    procedure Lookup_KeyLoopModifyAllOfNoRowRowByRowAfterAChange()
    var
        G: Record "NFF Global Head";
        H: Record "NFF Global Head";
        L: Record "NFF Line";
    begin
        SeedGlobal(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7);
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure Lookup_KeyLoopDeleteAllOfNoRowRowByRowAfterAChange()
    var
        G: Record "NFF Global Head";
        H: Record "NFF Global Head";
        L: Record "NFF Line";
    begin
        SeedGlobal(H);
        Commit();
        H.SetCurrentKey(Look);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        Commit();
        G.SetRange("Code", 'ZZ');
        G.DeleteAll();
        H.CalcFields(Look);
        Assert('0H2', Format(H.Next()) + H."Code");
    end;

    local procedure SeedGlobal(var H: Record "NFF Global Head")
    var
        Head: Record "NFF Head";
    begin
        Seed(Head);
        H.DeleteAll();
        H."Code" := 'H1';
        H.Insert();
        H."Code" := 'H2';
        H.Insert();
        H."Code" := 'H3';
        H.Insert();
    end;

    local procedure Seed(var H: Record "NFF Head")
    var
        L: Record "NFF Line";
    begin
        L.DeleteAll();
        H.DeleteAll();
        AddLine(1, 'H1', 10.5, 20260110D);
        AddLine(2, 'H1', 3, 20260210D);
        AddLine(3, 'H2', 7, 20260310D);
        AddHead('H1', 3);
        AddHead('H2', 2);
        AddHead('H3', 1);
        H.Get('H1');
    end;

    local procedure AddLine(Id: Integer; Owner: Code[10]; Amt: Decimal; Day: Date)
    var
        L: Record "NFF Line";
    begin
        L.Id := Id;
        L.Owner := Owner;
        L.Amt := Amt;
        L.Qty := Id;
        L.Day := Day;
        L.State := L.State::Closed;
        L.Insert();
    end;

    local procedure AddHead(HeadCode: Code[10]; Rank: Integer)
    var
        H: Record "NFF Head";
    begin
        H."Code" := HeadCode;
        H.Rank := Rank;
        H.Insert();
    end;

    local procedure Rows(var H: Record "NFF Head") Result: Text
    begin
        if H.FindSet() then
            repeat
                Result += H."Code" + ',';
            until H.Next() = 0;
    end;

    local procedure Assert(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
