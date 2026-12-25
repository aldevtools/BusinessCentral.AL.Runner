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
