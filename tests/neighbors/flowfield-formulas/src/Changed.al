// What the change serves; main refuses it (or raises an error Business Central does not raise).
codeunit 50110 "NFF Changed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SignedMin_CalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NMin);
        Assert('-3', Format(H.NMin));
    end;

    [Test]
    procedure SignedMax_CalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NMax);
        Assert('-10.5', Format(H.NMax));
    end;

    [Test]
    procedure SignedMin_NoRow()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.Get('H3');
        H.CalcFields(NMin);
        Assert('0', Format(H.NMin));
    end;

    [Test]
    procedure SignedLookup_CalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NLook);
        Assert('10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_CalcFieldsOfThree()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NMin, NLook, Total);
        Assert('-3 10.5 13.5', StrSubstNo('%1 %2 %3', H.NMin, H.NLook, H.Total));
    end;

    [Test]
    procedure SignedLookup_CalcFieldsInTableCode()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        Assert('10.5', H.CalcInTable());
    end;

    [Test]
    procedure SignedLookup_FilterCount()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(NLook, '<-10');
        Assert('1', Format(H.Count()));
    end;

    [Test]
    procedure SignedLookup_FilterRows()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(NLook, '<-1');
        Assert('H1,H2,', Rows(H));
    end;

    [Test]
    procedure SignedLookup_FilterThenCalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(NLook, '<-10');
        H.FindSet();
        H.CalcFields(NLook);
        Assert('10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_KeyRows()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        Assert('H1,H2,H3,', Rows(H));
    end;

    [Test]
    procedure SignedLookup_KeyRowsDescending()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook, Rank);
        H.Ascending(false);
        Assert('H3,H2,H1,', Rows(H));
    end;

    [Test]
    procedure SignedLookup_KeyLoopWithCalcFields()
    var
        H: Record "NFF Head";
        T: Text;
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        repeat
            H.CalcFields(NLook);
            T += H."Code" + Format(H.NLook) + ',';
        until H.Next() = 0;
        Assert('H110.5,H27,H30,', T);
    end;

    [Test]
    procedure UpperLimitOfFilter_Range()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(UpToF);
        Assert('13.5', Format(H.UpToF));
    end;

    [Test]
    procedure UpperLimitOfFilter_NotSet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(UpToF);
        Assert('20.5', Format(H.UpToF));
    end;

    [Test]
    procedure UpperLimit_DecimalFromValue()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(DecF, '>=7');
        asserterror H.CalcFields(UpToDec);
        Assert('The filter expression ">=7" applied to the field DecF in the NFF Head table results in more than one range.', GetLastErrorText());
    end;

    [Test]
    procedure UpperLimit_LastTwoEnumMembers()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(StateF, '%1|%2', H.StateF::Closed, H.StateF::Held);
        H.CalcFields(UpToState);
        Assert('3', Format(H.UpToState));
    end;

    [Test]
    procedure DateRangeOverIntegerField()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(Mixed);
        Assert('0', Format(H.Mixed));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsGet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetAutoCalcFields(NLook);
        H.Get('H2');
        Assert('7', Format(H.NLook));
    end;

    [Test]
    procedure UpperLimit_LastTwoMembersOfAnExtendedEnum()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(MoreF, '%1|%2', H.MoreF::Second, H.MoreF::Third);
        H.CalcFields(UpToMore);
        Assert('3', Format(H.UpToMore));
    end;

    [Test]
    procedure DateRangeOverIntegerField_RowBeyondSeven()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        L.Get(1);
        L.Qty := 8;
        L.Modify();
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(Mixed);
        Assert('0', Format(H.Mixed));
    end;

    [Test]
    procedure DateOverIntegerField_OneValue()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260210D);
        H.CalcFields(Mixed);
        Assert('0', Format(H.Mixed));
    end;

    [Test]
    procedure DateRangeOverIntegerField_StartsEarly()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 17530101D, 20260430D);
        H.CalcFields(Mixed);
        Assert('0', Format(H.Mixed));
    end;

    [Test]
    procedure DateRangeOverIntegerField_RowAtTheNumberOfADate()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        L.Get(1);
        L.Qty := 1479983;
        L.Modify();
        H.SetRange(DateF, 20260110D, 20260210D);
        H.CalcFields(Mixed);
        Assert('10.5', Format(H.Mixed));
    end;

    [Test]
    procedure DateFilterOverIntegerField_OpenStart()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(DateF, '..%1', 20260210D);
        H.CalcFields(Mixed);
        Assert('20.5', Format(H.Mixed));
    end;

    [Test]
    procedure SignedLookup_KeyLoopMovesCurrentRow()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
        N: Integer;
        T: Text;
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        repeat
            N += 1;
            T += H."Code" + ',';
            if (N < 9) and (H."Code" = 'H1') then begin
                L.Get(1);
                L.Amt := 1;
                L.Modify();
            end;
        until (N > 9) or (H.Next() = 0);
        Assert('H1,H2,H1,H3,', T);
    end;

    [Test]
    procedure SignedLookup_KeyLoopMovesCurrentRowWithCalcFields()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
        N: Integer;
        T: Text;
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        repeat
            N += 1;
            T += H."Code" + ',';
            if (N < 9) and (H."Code" = 'H1') then begin
                L.Get(1);
                L.Amt := 1;
                L.Modify();
            end;
            H.CalcFields(NLook);
        until (N > 9) or (H.Next() = 0);
        Assert('H1,H2,H1,H3,', T);
    end;

    [Test]
    procedure Lookup_KeyLoopMovesCurrentRowWithCalcFields()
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
            H.CalcFields(Look);
        until (N > 9) or (H.Next() = 0);
        Assert('H3,H2,H1,H2,', T);
    end;

    [Test]
    procedure SignedLookup_KeyLoopAfterAWriteTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.Get('H3');
        G.Rank := 9;
        G.Modify();
        asserterror Error('taken back');
        H.CalcFields(NLook);
        Assert('0', Format(H.Next()));
    end;

    [Test]
    procedure SignedLookup_KeyLoopAfterAnEarlierWriteTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        G.Get('H3');
        G.Rank := 9;
        G.Modify();
        H.SetCurrentKey(NLook);
        H.FindSet();
        L.Get(3);
        L.Amt := 9;
        L.Modify();
        asserterror Error('taken back');
        H.CalcFields(NLook);
        H.Next();
        Assert('H2', H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopValueOfTheRowTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        L.Get(1);
        L.Amt := 20;
        L.Modify();
        H.SetCurrentKey(NLook);
        H.FindSet();
        asserterror Error('taken back');
        Assert('1H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopValueChangedInTheLoopTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        L.Get(1);
        L.Amt := 20;
        L.Modify();
        asserterror Error('taken back');
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopValueOfTheRowTakenBack_CalcFields()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        L.Get(1);
        L.Amt := 20;
        L.Modify();
        H.SetCurrentKey(NLook);
        H.FindSet();
        asserterror Error('taken back');
        H.CalcFields(NLook);
        Assert('1H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopValueChangedInTheLoopTakenBack_CalcFields()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        L.Get(1);
        L.Amt := 20;
        L.Modify();
        asserterror Error('taken back');
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopWriteInAnotherCompany()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        G.ChangeCompany('NFF Other Co');
        if not G.Get('H3') then begin
            G."Code" := 'H3';
            G.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.Get('H3');
        G.Rank := 9;
        G.Modify();
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopWriteInAnotherCompanyTakenBack()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        G.ChangeCompany('NFF Other Co');
        if not G.Get('H3') then begin
            G."Code" := 'H3';
            G.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.Get('H3');
        G.Rank := 9;
        G.Modify();
        asserterror Error('taken back');
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopLockInAnotherCompany()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.ChangeCompany('NFF Other Co');
        G.LockTable();
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopFailedModify()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G."Code" := 'ZZ';
        if G.Modify() then;
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopFailedInsert()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G."Code" := 'H3';
        if G.Insert() then;
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopLockTable()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.LockTable();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfNoRow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7);
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopDeleteAllOfNoRow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.DeleteAll();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    // Row by row (the database events of the table are on), it finds nothing and the set stays open.
    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfNoRowRowByRow()
    var
        G: Record "NFF Global Head";
        H: Record "NFF Global Head";
    begin
        SeedGlobal(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7);
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopDeleteAllOfNoRowRowByRow()
    var
        G: Record "NFF Global Head";
        H: Record "NFF Global Head";
    begin
        SeedGlobal(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.DeleteAll();
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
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

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfARow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'H3');
        G.ModifyAll(Rank, 7);
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopDeleteAllOfARow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'H3');
        G.DeleteAll();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopOfASharedTableWriteThroughAnotherCompany()
    var
        G: Record "NFF Shared Head";
        H: Record "NFF Shared Head";
    begin
        SeedShared(H);
        Commit();
        G.ChangeCompany('NFF Other Co');
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.Get('H3');
        G.Rank := 9;
        G.Modify();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyToATakenUniqueValue()
    var
        G: Record "NFF Shared Head";
        H: Record "NFF Shared Head";
    begin
        SeedShared(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.Get('H3');
        G.Uq := 2;
        asserterror G.Modify();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopInsertOfATakenUniqueValue()
    var
        G: Record "NFF Shared Head";
        H: Record "NFF Shared Head";
    begin
        SeedShared(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G."Code" := 'H9';
        G.Uq := 2;
        if G.Insert() then;
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopStaleModify()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
        Other: Record "NFF Head";
    begin
        Seed(H);
        G.Get('H3');
        Other.Get('H3');
        Other.Rank := 8;
        Other.Modify();
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        asserterror G.Modify();
        H.CalcFields(NLook);
        Assert('0H1', Format(H.Next()) + H."Code");
    end;

    // Refused, so it stays last: every test after a refused one carries its flag.
    [Test]
    procedure SignedLookup_KeyLoopTruncateOfNoRow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.Truncate();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    local procedure SeedShared(var H: Record "NFF Shared Head")
    var
        L: Record "NFF Shared Line";
        I: Integer;
    begin
        L.DeleteAll();
        H.DeleteAll();
        for I := 1 to 3 do begin
            L.Id := I;
            L.Owner := 'H' + Format(I);
            L.Amt := 10 - I;
            L.Insert();
            H."Code" := L.Owner;
            H.Uq := I;
            H.Insert();
        end;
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
