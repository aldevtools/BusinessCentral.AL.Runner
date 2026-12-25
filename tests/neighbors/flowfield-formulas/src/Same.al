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
    procedure SignedCountAndExist()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NCount, NExist);
        Assert('-2 No', StrSubstNo('%1 %2', H.NCount, H.NExist));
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
    procedure UpperLimit_FirstTwoEnumMembers()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(StateF, '%1|%2', H.StateF::Open, H.StateF::Closed);
        asserterror H.CalcFields(UpToState);
        Assert('DB:NotIntervalFilter', GetLastErrorCode());
    end;

    [Test]
    procedure UpperLimit_LastTwoEnumMembersReversed()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(StateF, '%1|%2', H.StateF::Held, H.StateF::Closed);
        asserterror H.CalcFields(UpToState);
        Assert('DB:NotIntervalFilter', GetLastErrorCode());
    end;

    [Test]
    procedure UpperLimit_EnumPairRowBeyondLast()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Seed(H);
        L.Get(1);
        RR.GetTable(L);
        FR := RR.Field(L.FieldNo(State));
        FR.Value := 7;
        RR.Modify();
        H.SetFilter(StateF, '%1|%2', H.StateF::Closed, H.StateF::Held);
        asserterror H.CalcFields(UpToState);
        Assert('DB:NotIntervalFilter', GetLastErrorCode());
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
