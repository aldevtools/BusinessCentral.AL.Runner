// What no corpus test measures: refused on main and on the branch. A codeunit of its own, because a refused test marks the later ones.
codeunit 50112 "NFF Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SignedMin_Filter()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(NMin, '<-1');
        Assert('2', Format(H.Count()));
    end;

    [Test]
    procedure SignedMin_Key()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NMin);
        Assert('H2,H1,H3,', Rows(H));
    end;

    [Test]
    procedure SignedMin_Integer()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(NMinInt);
        Assert('-1', Format(H.NMinInt));
    end;

    [Test]
    procedure SignedMin_FieldRef()
    var
        H: Record "NFF Head";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Seed(H);
        RR.GetTable(H);
        FR := RR.Field(H.FieldNo(NMin));
        FR.CalcField();
        Assert('-3', Format(FR.Value()));
    end;

    [Test]
    procedure SignedMin_TemporaryRecord()
    var
        H: Record "NFF Head";
        X: Record "NFF Head" temporary;
    begin
        Seed(H);
        X."Code" := 'H1';
        X.Insert();
        X.CalcFields(NMin);
        Assert('-3', Format(X.NMin));
    end;

    [Test]
    procedure SignedLookup_FindFirst()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetFilter(NLook, '<-1');
        H.FindFirst();
        Assert('H1', H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyBufferBeforeCalcFields()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        Assert('-10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_Query()
    var
        H: Record "NFF Head";
        QN: Query "NFF Signed Look";
    begin
        Seed(H);
        QN.Open();
        QN.Read();
        Assert('-10.5', Format(QN.V));
    end;

    [Test]
    procedure SignedLookup_ConditionOfAnotherFormula()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.CalcFields(OverSigned);
        Assert('1', Format(H.OverSigned));
    end;

    [Test]
    procedure UpperLimitOfFilter_OneValue()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260210D);
        H.CalcFields(UpToF);
        Assert('13.5', Format(H.UpToF));
    end;

    [Test]
    procedure UpperLimitOfFilter_Filter()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.SetFilter(UpToF, '>1');
        Assert('3', Format(H.Count()));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsFindSet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetAutoCalcFields(NLook);
        H.FindSet();
        Assert('-10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsFindFirst()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetAutoCalcFields(NLook);
        H.FindFirst();
        Assert('-10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsNext()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetAutoCalcFields(NLook);
        H.FindSet();
        H.Next();
        Assert('-7', Format(H.NLook));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsRecordRef()
    var
        H: Record "NFF Head";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Seed(H);
        RR.GetTable(H);
        RR.SetAutoCalcFields(H.FieldNo(NLook));
        RR.FindFirst();
        FR := RR.Field(H.FieldNo(NLook));
        Assert('-10.5', Format(FR.Value()));
    end;

    [Test]
    procedure SignedLookup_SetAutoCalcFieldsUnderItsKey()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.SetAutoCalcFields(NLook);
        H.FindSet();
        Assert('-10.5', Format(H.NLook));
    end;

    [Test]
    procedure SignedMin_SetAutoCalcFieldsGet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetAutoCalcFields(NMin);
        H.Get('H1');
        Assert('-3', Format(H.NMin));
    end;

    [Test]
    procedure UpperLimitOfFilter_SetAutoCalcFieldsGet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.SetAutoCalcFields(UpToF);
        H.Get('H1');
        Assert('13.5', Format(H.UpToF));
    end;

    [Test]
    procedure DateRangeOverIntegerField_SetAutoCalcFieldsGet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetRange(DateF, 20260110D, 20260210D);
        H.SetAutoCalcFields(Mixed);
        H.Get('H1');
        Assert('0', Format(H.Mixed));
    end;

    [Test]
    procedure SignedLookup_KeyLoopTurned()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        H.Next();
        H.Next(-1);
        Assert('H1', H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopAfterGet()
    var
        H: Record "NFF Head";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        H.Get('H2');
        Assert('0', Format(H.Next()));
    end;

    [Test]
    procedure SignedLookup_KeyLoopReadsTheRowAgain()
    var
        H: Record "NFF Head";
        L: Record "NFF Line";
    begin
        Seed(H);
        H.SetCurrentKey(NLook);
        H.FindSet();
        H.Next();
        L.Get(3);
        L.Amt := 12;
        L.Modify();
        H.SetCurrentKey("Code");
        H.Get('H2');
        H.CalcFields(NLook);
        H.SetCurrentKey(NLook);
        Assert('0', Format(H.Next()));
    end;

    // A bulk write over no row is not served, by either route (runner issue 12672). The values are BC's.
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

    // Row by row: the database events of the table are on.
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
    procedure SignedLookup_KeyLoopModifyAllOfNoMarkedRow()
    var
        G: Record "NFF Head";
        H: Record "NFF Head";
    begin
        Seed(H);
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.MarkedOnly(true);
        G.ModifyAll(Rank, 7);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    // A write refused for the value it carries: whether it closes the loop's set of rows is not measured.
    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfADateOutOfRange()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
    begin
        SeedAutoLoop(H);
        asserterror G.ModifyAll(Day, 17530615D);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyOfAnAutoIncrementField()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
    begin
        SeedAutoLoop(H);
        G.Get('H2');
        G.No := 99;
        asserterror G.Modify();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfAnAutoIncrementField()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
    begin
        SeedAutoLoop(H);
        asserterror G.ModifyAll(No, 99);
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyAllOfSystemId()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
    begin
        SeedAutoLoop(H);
        asserterror G.ModifyAll(SystemId, CreateGuid());
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopModifyOfADateOutOfRange()
    var
        H: Record "NFF Auto Head";
        G: Record "NFF Auto Head";
    begin
        SeedAutoLoop(H);
        G.Get('H2');
        G.Day := 17530615D;
        asserterror G.Modify();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopInsertOfADateOutOfRange()
    var
        H: Record "NFF Day Head";
        G: Record "NFF Day Head";
    begin
        SeedDayLoop(H);
        G.Day := 17530615D;
        asserterror
        begin
            G.Insert();
            if G.Count() = 0 then;
        end;
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    [Test]
    procedure SignedLookup_KeyLoopRenameToADateOutOfRange()
    var
        H: Record "NFF Day Head";
    begin
        SeedDayLoop(H);
        asserterror RenameToADateOutOfRange();
        H.CalcFields(NLook);
        Assert('?', Format(H.Next()) + H."Code");
    end;

    // The record that raised is gone when the error is caught.
    local procedure RenameToADateOutOfRange()
    var
        G: Record "NFF Day Head";
    begin
        G.Get(20260102D);
        G.Rename(17530615D);
    end;

    local procedure SeedDayLoop(var H: Record "NFF Day Head")
    var
        G: Record "NFF Day Head";
        L: Record "NFF Line";
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, 'H1', 10.5, 20260110D);
        AddLine(3, 'H2', 7, 20260310D);
        AddDayHead(20260101D, 'H1');
        AddDayHead(20260102D, 'H2');
        AddDayHead(20260103D, 'H3');
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        L.Get(1);
        L.Amt := 1;
        L.Modify();
        Commit();
    end;

    local procedure AddDayHead(Day: Date; HeadCode: Code[10])
    var
        G: Record "NFF Day Head";
    begin
        G.Day := Day;
        G."Code" := HeadCode;
        G.Insert();
    end;

    // The loop is on its first row, whose looked up value has moved since.
    local procedure SeedAutoLoop(var H: Record "NFF Auto Head")
    var
        G: Record "NFF Auto Head";
        L: Record "NFF Line";
    begin
        L.DeleteAll();
        G.DeleteAll();
        AddLine(1, 'H1', 10.5, 20260110D);
        AddLine(3, 'H2', 7, 20260310D);
        AddAutoHead('H1');
        AddAutoHead('H2');
        AddAutoHead('H3');
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        L.Get(1);
        L.Amt := 1;
        L.Modify();
        Commit();
    end;

    local procedure AddAutoHead(HeadCode: Code[10])
    var
        G: Record "NFF Auto Head";
    begin
        G."Code" := HeadCode;
        G.Insert();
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
