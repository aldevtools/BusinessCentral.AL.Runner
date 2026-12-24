table 50100 WBRSetup
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; FDec; Decimal) { }
        field(3; FInt; Integer) { }
        field(4; FCode; Code[10]) { }
        field(5; FText; Text[20]) { }
        field(6; FBool; Boolean) { }
        field(7; FDT; DateTime) { }
        field(8; FDate; Date) { }
    }
    keys { key(PK; "Code") { } }
}

table 50101 WBRAmt
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Row Id"; Integer) { }
        field(3; ADec; Decimal) { }
        field(4; AInt; Integer) { }
        field(5; ADate; Date) { }
    }
    keys { key(PK; "Entry No.") { } }
}

table 50102 WBRRow
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Grp; Integer) { }
        field(10; SumF; Decimal) { FieldClass = FlowField; CalcFormula = sum(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(11; NegSum; Decimal) { FieldClass = FlowField; CalcFormula = - sum(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(12; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count(WBRAmt where("Row Id" = field(Id))); }
        field(13; NegCnt; Integer) { FieldClass = FlowField; CalcFormula = - count(WBRAmt where("Row Id" = field(Id))); }
        field(14; Has; Boolean) { FieldClass = FlowField; CalcFormula = exist(WBRAmt where("Row Id" = field(Id))); }
        field(15; NotHas; Boolean) { FieldClass = FlowField; CalcFormula = - exist(WBRAmt where("Row Id" = field(Id))); }
        field(16; AvgF; Decimal) { FieldClass = FlowField; CalcFormula = average(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(17; NegAvg; Decimal) { FieldClass = FlowField; CalcFormula = - average(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(18; MinF; Integer) { FieldClass = FlowField; CalcFormula = min(WBRAmt.AInt where("Row Id" = field(Id))); }
        field(19; NegMin; Integer) { FieldClass = FlowField; CalcFormula = - min(WBRAmt.AInt where("Row Id" = field(Id))); }
        field(20; MaxF; Integer) { FieldClass = FlowField; CalcFormula = max(WBRAmt.AInt where("Row Id" = field(Id))); }
        field(21; NegMax; Integer) { FieldClass = FlowField; CalcFormula = - max(WBRAmt.AInt where("Row Id" = field(Id))); }
        field(22; MaxDate; Date) { FieldClass = FlowField; CalcFormula = max(WBRAmt.ADate where("Row Id" = field(Id))); }
        field(23; MinDec; Decimal) { FieldClass = FlowField; CalcFormula = min(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(24; LDec; Decimal) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FDec where("Code" = field("Setup Code"))); }
        field(25; NegLDec; Decimal) { FieldClass = FlowField; CalcFormula = - lookup(WBRSetup.FDec where("Code" = field("Setup Code"))); }
        field(26; LInt; Integer) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FInt where("Code" = field("Setup Code"))); }
        field(27; NegLInt; Integer) { FieldClass = FlowField; CalcFormula = - lookup(WBRSetup.FInt where("Code" = field("Setup Code"))); }
        field(28; LCode; Code[10]) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FCode where("Code" = field("Setup Code"))); }
        field(29; LText; Text[20]) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FText where("Code" = field("Setup Code"))); }
        field(30; LBool; Boolean) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FBool where("Code" = field("Setup Code"))); }
        field(31; LDT; DateTime) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FDT where("Code" = field("Setup Code"))); }
        field(32; LDate; Date) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FDate where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Id) { } }
}

table 50103 WBRTemp
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Grp; Integer) { }
        field(10; SumF; Decimal) { FieldClass = FlowField; CalcFormula = sum(WBRAmt.ADec where("Row Id" = field(Id))); }
        field(11; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count(WBRAmt where("Row Id" = field(Id))); }
        field(12; LText; Text[20]) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FText where("Code" = field("Setup Code"))); }
        field(13; LBool; Boolean) { FieldClass = FlowField; CalcFormula = lookup(WBRSetup.FBool where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Id) { } }
}

table 50104 WBRPC
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50105 WBRShared
{
    DataPerCompany = false;
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50106 WBRTT
{
    TableType = Temporary;
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50110 WBRMethods
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure M_SumF()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF);
        T += 'SumF used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegSum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegSum);
        T += 'NegSum used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegSum);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_Cnt()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Cnt);
        T += 'Cnt used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Cnt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegCnt()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegCnt);
        T += 'NegCnt used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegCnt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_Has()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Has);
        T += 'Has used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Has);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NotHas()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NotHas);
        T += 'NotHas used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NotHas);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_AvgF()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(AvgF);
        T += 'AvgF used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(AvgF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegAvg()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegAvg);
        T += 'NegAvg used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegAvg);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_MinF()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(MinF);
        T += 'MinF used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(MinF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegMin()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegMin);
        T += 'NegMin used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegMin);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_MaxF()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(MaxF);
        T += 'MaxF used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(MaxF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegMax()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegMax);
        T += 'NegMax used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegMax);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_MaxDate()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(MaxDate);
        T += 'MaxDate used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(MaxDate);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_MinDec()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(MinDec);
        T += 'MinDec used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(MinDec);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LDec()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LDec);
        T += 'LDec used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LDec);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegLDec()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegLDec);
        T += 'NegLDec used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegLDec);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LInt()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LInt);
        T += 'LInt used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LInt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_NegLInt()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(NegLInt);
        T += 'NegLInt used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(NegLInt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LCode()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LCode);
        T += 'LCode used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LCode);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LText()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LText);
        T += 'LText used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LBool()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LBool);
        T += 'LBool used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LBool);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LDT()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LDT);
        T += 'LDT used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LDT);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure M_LDate()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LDate);
        T += 'LDate used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LDate);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    local procedure Init(var P: Record WBRRow)
    var
        S: Record WBRSetup;
        A: Record WBRAmt;
        I: Integer;
    begin
        P.DeleteAll();
        S.DeleteAll();
        A.DeleteAll();
        for I := 1 to 3 do begin
            S.Init();
            S."Code" := 'S' + Format(I);
            S.FDec := 10 - I;
            S.FInt := 10 - I;
            S.FCode := 'C' + Format(4 - I);
            S.FText := 'T' + Format(4 - I);
            S.FBool := I = 1;
            S.FDT := CreateDateTime(DMY2Date(4 - I, 1, 2025), 120000T);
            S.FDate := DMY2Date(4 - I, 1, 2025);
            S.Insert();
            P.Init();
            P.Id := I;
            P.Grp := 4 - I;
            P."Setup Code" := 'S' + Format(I);
            P.Insert();
            A.Init();
            A."Entry No." := I;
            A."Row Id" := I;
            A.ADec := 10 - I;
            A.AInt := 10 - I;
            A.ADate := DMY2Date(4 - I, 1, 2025);
            A.Insert();
        end;
        Commit();
    end;

    local procedure Fill(var P: Record WBRRow; var Tmp: Record WBRRow temporary)
    begin
        Init(P);
        if P.FindSet() then
            repeat
                Tmp := P;
                Tmp.Insert();
            until P.Next() = 0;
    end;

    local procedure Order(var P: Record WBRRow temporary) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

codeunit 50111 WBRKeys
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure K_One()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF);
        T += 'One used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_TwoAdj()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, Cnt);
        T += 'TwoAdj used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, Cnt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_TwoRev()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Cnt, SumF);
        T += 'TwoRev used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Cnt, SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_TwoApart()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, Grp, Cnt);
        T += 'TwoApart used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, Grp, Cnt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_ThreeAdj()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, Cnt, Has);
        T += 'ThreeAdj used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, Cnt, Has);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_ThreeRev()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Has, Cnt, SumF);
        T += 'ThreeRev used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Has, Cnt, SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_ThreeApart()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, Grp, Cnt, Id, Has);
        T += 'ThreeApart used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, Grp, Cnt, Id, Has);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_ThreeLead()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Grp, SumF, Cnt, Has);
        T += 'ThreeLead used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Grp, SumF, Cnt, Has);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_TwoLookups()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LInt, LText);
        T += 'TwoLookups used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LInt, LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_BoolText()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LBool, LText);
        T += 'BoolText used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LBool, LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_TextSum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LText, SumF);
        T += 'TextSum used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LText, SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_BoolSum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LBool, SumF);
        T += 'BoolSum used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LBool, SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_SumText()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, LText);
        T += 'SumText used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_GrpBool()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Grp, LBool);
        T += 'GrpBool used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Grp, LBool);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure K_GrpText()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(Grp, LText);
        T += 'GrpText used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(Grp, LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    local procedure Init(var P: Record WBRRow)
    var
        S: Record WBRSetup;
        A: Record WBRAmt;
        I: Integer;
    begin
        P.DeleteAll();
        S.DeleteAll();
        A.DeleteAll();
        for I := 1 to 3 do begin
            S.Init();
            S."Code" := 'S' + Format(I);
            S.FDec := 10 - I;
            S.FInt := 10 - I;
            S.FCode := 'C' + Format(4 - I);
            S.FText := 'T' + Format(4 - I);
            S.FBool := I = 1;
            S.FDT := CreateDateTime(DMY2Date(4 - I, 1, 2025), 120000T);
            S.FDate := DMY2Date(4 - I, 1, 2025);
            S.Insert();
            P.Init();
            P.Id := I;
            P.Grp := 4 - I;
            P."Setup Code" := 'S' + Format(I);
            P.Insert();
            A.Init();
            A."Entry No." := I;
            A."Row Id" := I;
            A.ADec := 10 - I;
            A.AInt := 10 - I;
            A.ADate := DMY2Date(4 - I, 1, 2025);
            A.Insert();
        end;
        Commit();
    end;

    local procedure Fill(var P: Record WBRRow; var Tmp: Record WBRRow temporary)
    begin
        Init(P);
        if P.FindSet() then
            repeat
                Tmp := P;
                Tmp.Insert();
            until P.Next() = 0;
    end;

    local procedure Order(var P: Record WBRRow temporary) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

codeunit 50112 WBRKinds
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TT_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRTemp;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        Tmp.DeleteAll();
        if P.FindSet() then
            repeat
                Tmp.Init();
                Tmp.Id := P.Id;
                Tmp.Grp := P.Grp;
                Tmp."Setup Code" := P."Setup Code";
                Tmp.Insert();
            until P.Next() = 0;
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF);
        T += 'Sum used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure TT_SumCnt()
    var
        P: Record WBRRow;
        Tmp: Record WBRTemp;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        Tmp.DeleteAll();
        if P.FindSet() then
            repeat
                Tmp.Init();
                Tmp.Id := P.Id;
                Tmp.Grp := P.Grp;
                Tmp."Setup Code" := P."Setup Code";
                Tmp.Insert();
            until P.Next() = 0;
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(SumF, Cnt);
        T += 'SumCnt used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(SumF, Cnt);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure TT_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRTemp;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        Tmp.DeleteAll();
        if P.FindSet() then
            repeat
                Tmp.Init();
                Tmp.Id := P.Id;
                Tmp.Grp := P.Grp;
                Tmp."Setup Code" := P."Setup Code";
                Tmp.Insert();
            until P.Next() = 0;
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LText);
        T += 'Text used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LText);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    procedure TT_Bool()
    var
        P: Record WBRRow;
        Tmp: Record WBRTemp;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        Tmp.DeleteAll();
        if P.FindSet() then
            repeat
                Tmp.Init();
                Tmp.Id := P.Id;
                Tmp.Grp := P.Grp;
                Tmp."Setup Code" := P."Setup Code";
                Tmp.Insert();
            until P.Next() = 0;
        Tmp.SetCurrentKey(Id);
        Ok := Tmp.SetCurrentKey(LBool);
        T += 'Bool used=' + Format(Ok, 0, 9) + ' ' + Tmp.CurrentKey() + ' ' + Order(Tmp);
        asserterror begin
            Tmp.SetCurrentKey(LBool);
            Error('NOERR %1 %2', Tmp.CurrentKey(), Order(Tmp));
        end;
        T += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Error('OBS %1', T);
    end;

    [Test]
    [HandlerFunctions('Page_TemporaryHandler')]
    procedure Page_Temporary()
    var
        P: Record WBRRow;
    begin
        Init(P);
        Page.RunModal(Page::WBRTempPage);
    end;

    [ModalPageHandler]
    procedure Page_TemporaryHandler(var Pg: TestPage WBRTempPage)
    begin
        if Pg.Result.Value().TrimEnd() <> 'sum used=false Id 123 stmt=Sorting cannot be done based on the SumF field(s) in the WBRRow table. DB:Ok ## text used=false Id 123 stmt=Sorting cannot be done based on the LText field(s) in the WBRRow table. DB:Ok ##' then
            Error('OBS %1', Pg.Result.Value());
    end;

    [Test]
    procedure Page_SourceTableView()
    var
        P: Record WBRRow;
    begin
        Init(P);
        asserterror Page.RunModal(Page::WBRViewPage);
        if GetLastErrorText() <> 'Sorting cannot be done based on the SumF field(s) in the WBRRow table.' then
            Error('OBS %1', GetLastErrorText());
    end;


    local procedure Init(var P: Record WBRRow)
    var
        S: Record WBRSetup;
        A: Record WBRAmt;
        I: Integer;
    begin
        P.DeleteAll();
        S.DeleteAll();
        A.DeleteAll();
        for I := 1 to 3 do begin
            S.Init();
            S."Code" := 'S' + Format(I);
            S.FDec := 10 - I;
            S.FInt := 10 - I;
            S.FCode := 'C' + Format(4 - I);
            S.FText := 'T' + Format(4 - I);
            S.FBool := I = 1;
            S.FDT := CreateDateTime(DMY2Date(4 - I, 1, 2025), 120000T);
            S.FDate := DMY2Date(4 - I, 1, 2025);
            S.Insert();
            P.Init();
            P.Id := I;
            P.Grp := 4 - I;
            P."Setup Code" := 'S' + Format(I);
            P.Insert();
            A.Init();
            A."Entry No." := I;
            A."Row Id" := I;
            A.ADec := 10 - I;
            A.AInt := 10 - I;
            A.ADate := DMY2Date(4 - I, 1, 2025);
            A.Insert();
        end;
        Commit();
    end;

    local procedure Order(var P: Record WBRTemp) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

codeunit 50113 WBRRoutes
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure View_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        asserterror begin
            Tmp.SetView('SORTING(SumF)');
            Error('NOERR %1 %2 %3', Tmp.CurrentKey(), Order(Tmp), Tmp.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure ViewDesc_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        asserterror begin
            Tmp.SetView('SORTING(SumF) ORDER(Descending) WHERE(Grp=FILTER(>1))');
            Error('NOERR %1 %2 %3', Tmp.CurrentKey(), Order(Tmp), Tmp.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Copy_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(SumF);
        asserterror begin
            Tmp.Copy(P);
            Error('NOERR %1 %2 n=%3', Tmp.CurrentKey(), Order(Tmp), Tmp.Count());
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure SetTable_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(SumF);
        R.GetTable(P);
        asserterror begin
            R.SetTable(Tmp);
            Error('NOERR %1 %2 n=%3', Tmp.CurrentKey(), Order(Tmp), Tmp.Count());
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure CopyFilters_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(SumF);
        Tmp.CopyFilters(P);
        T := Tmp.CurrentKey() + ' ' + Order(Tmp);
        Error('OBS %1', T);
    end;

    [Test]
    procedure RecRefView_Sum()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        R.Open(Database::WBRRow, true);
        asserterror begin
            R.SetView('SORTING(SumF)');
            Error('NOERR %1', R.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure View_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        asserterror begin
            Tmp.SetView('SORTING(LText)');
            Error('NOERR %1 %2 %3', Tmp.CurrentKey(), Order(Tmp), Tmp.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure ViewDesc_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        asserterror begin
            Tmp.SetView('SORTING(LText) ORDER(Descending) WHERE(Grp=FILTER(>1))');
            Error('NOERR %1 %2 %3', Tmp.CurrentKey(), Order(Tmp), Tmp.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Copy_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(LText);
        asserterror begin
            Tmp.Copy(P);
            Error('NOERR %1 %2 n=%3', Tmp.CurrentKey(), Order(Tmp), Tmp.Count());
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure SetTable_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(LText);
        R.GetTable(P);
        asserterror begin
            R.SetTable(Tmp);
            Error('NOERR %1 %2 n=%3', Tmp.CurrentKey(), Order(Tmp), Tmp.Count());
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    [Test]
    procedure CopyFilters_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        Ok: Boolean;
        T: Text;
    begin
        Fill(P, Tmp);
        P.SetCurrentKey(LText);
        Tmp.CopyFilters(P);
        T := Tmp.CurrentKey() + ' ' + Order(Tmp);
        Error('OBS %1', T);
    end;

    [Test]
    procedure RecRefView_Text()
    var
        P: Record WBRRow;
        Tmp: Record WBRRow temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Init(P);
        R.Open(Database::WBRRow, true);
        asserterror begin
            R.SetView('SORTING(LText)');
            Error('NOERR %1', R.GetView(false));
        end;
        T := GetLastErrorText() + ' ' + GetLastErrorCode();
        Error('OBS %1', T);
    end;

    local procedure Init(var P: Record WBRRow)
    var
        S: Record WBRSetup;
        A: Record WBRAmt;
        I: Integer;
    begin
        P.DeleteAll();
        S.DeleteAll();
        A.DeleteAll();
        for I := 1 to 3 do begin
            S.Init();
            S."Code" := 'S' + Format(I);
            S.FDec := 10 - I;
            S.FInt := 10 - I;
            S.FCode := 'C' + Format(4 - I);
            S.FText := 'T' + Format(4 - I);
            S.FBool := I = 1;
            S.FDT := CreateDateTime(DMY2Date(4 - I, 1, 2025), 120000T);
            S.FDate := DMY2Date(4 - I, 1, 2025);
            S.Insert();
            P.Init();
            P.Id := I;
            P.Grp := 4 - I;
            P."Setup Code" := 'S' + Format(I);
            P.Insert();
            A.Init();
            A."Entry No." := I;
            A."Row Id" := I;
            A.ADec := 10 - I;
            A.AInt := 10 - I;
            A.ADate := DMY2Date(4 - I, 1, 2025);
            A.Insert();
        end;
        Commit();
    end;

    local procedure Fill(var P: Record WBRRow; var Tmp: Record WBRRow temporary)
    begin
        Init(P);
        if P.FindSet() then
            repeat
                Tmp := P;
                Tmp.Insert();
            until P.Next() = 0;
    end;

    local procedure Order(var P: Record WBRRow temporary) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

codeunit 50114 WBRRename
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ren_WBRPC_Rec_home()
    var
        X: Record WBRPC temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRPC_Rec_other()
    var
        X: Record WBRPC temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRPC_Ref_home()
    var
        X: Record WBRPC temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRPC_Ref_other()
    var
        X: Record WBRPC temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRShared_Rec_home()
    var
        X: Record WBRShared temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRShared_Rec_other()
    var
        X: Record WBRShared temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRShared_Ref_home()
    var
        X: Record WBRShared temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRShared_Ref_other()
    var
        X: Record WBRShared temporary;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRTT_Rec_home()
    var
        X: Record WBRTT;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRTT_Rec_other()
    var
        X: Record WBRTT;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRTT_Ref_home()
    var
        X: Record WBRTT;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        X.AddLink('wbr:a', 'A');
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    procedure Ren_WBRTT_Ref_other()
    var
        X: Record WBRTT;
        R: RecordRef;
        Ok: Boolean;
        T: Text;
    begin
        Clean();
        X.ChangeCompany(Other());
        X."No." := 1;
        X.Insert();
        Link(X.RecordId(), 'h', CompanyName());
        Link(X.RecordId(), 'o', Other());
        R.GetTable(X);
        R.Rename(2);
        T := Links();
        Error('OBS %1', T);
    end;

    [Test]
    [HandlerFunctions('RenPageHandler')]
    procedure Ren_Page()
    begin
        Clean();
        Page.RunModal(Page::WBRRenPage);
    end;

    [ModalPageHandler]
    procedure RenPageHandler(var Pg: TestPage WBRRenPage)
    begin
        if Pg.Result.Value().TrimEnd() <> 'WBRPC: 1' then
            Error('OBS %1', Pg.Result.Value());
    end;

    local procedure Other(): Text[30]
    begin
        exit('WB6 OTHER CO');
    end;

    local procedure Clean()
    var
        C: Record Company;
        L: Record "Record Link";
    begin
        if not C.Get(Other()) then begin
            C.Init();
            C.Name := Other();
            C.Insert();
        end;
        L.SetFilter(URL1, 'wbr:*');
        L.DeleteAll();
        Commit();
    end;

    local procedure Link(Rid: RecordId; Tag: Text; Co: Text[30])
    var
        L: Record "Record Link";
    begin
        L.Init();
        L."Record ID" := Rid;
        L.URL1 := 'wbr:' + Tag;
        L.Company := Co;
        L.Insert(true);
    end;

    local procedure Links() T: Text
    var
        L: Record "Record Link";
        R: Text;
    begin
        L.SetFilter(URL1, 'wbr:*');
        if L.FindSet() then
            repeat
                R := Format(L."Record ID");
                T += CopyStr(L.URL1, 5) + '@' + CopyStr(R, StrPos(R, ':') + 1) + ' ';
            until L.Next() = 0;
    end;
}

page 50100 WBRTempPage
{
    PageType = Card;
    SourceTable = WBRRow;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Result; Result) { ApplicationArea = All; }
        }
    }

    var
        Result: Text;

    trigger OnOpenPage()
    var
        P: Record WBRRow;
        Ok: Boolean;
    begin
        if P.FindSet() then
            repeat
                Rec := P;
                Rec.Insert();
            until P.Next() = 0;
        Rec.SetCurrentKey(Id);
        Ok := Rec.SetCurrentKey(SumF);
        Result += 'sum used=' + Format(Ok, 0, 9) + ' ' + Rec.CurrentKey() + ' ' + Order(Rec);
        asserterror begin
            Rec.SetCurrentKey(SumF);
            Error('NOERR %1 %2', Rec.CurrentKey(), Order(Rec));
        end;
        Result += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
        Rec.SetCurrentKey(Id);
        Ok := Rec.SetCurrentKey(LText);
        Result += 'text used=' + Format(Ok, 0, 9) + ' ' + Rec.CurrentKey() + ' ' + Order(Rec);
        asserterror begin
            Rec.SetCurrentKey(LText);
            Error('NOERR %1 %2', Rec.CurrentKey(), Order(Rec));
        end;
        Result += ' stmt=' + GetLastErrorText() + ' ' + GetLastErrorCode() + ' ## ';
        ClearLastError();
    end;

    local procedure Order(var P: Record WBRRow temporary) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

page 50101 WBRViewPage
{
    PageType = Card;
    SourceTable = WBRRow;
    SourceTableTemporary = true;
    SourceTableView = sorting(SumF);

    layout
    {
        area(Content)
        {
            field(Result; Result) { ApplicationArea = All; }
        }
    }

    var
        Result: Text;

    trigger OnOpenPage()
    var
        P: Record WBRRow;
    begin
        if P.FindSet() then
            repeat
                Rec := P;
                Rec.Insert();
            until P.Next() = 0;
        Result := Rec.CurrentKey() + ' ' + Order(Rec);
    end;

    local procedure Order(var P: Record WBRRow temporary) T: Text
    begin
        if P.FindSet() then
            repeat
                T += Format(P.Id);
            until P.Next() = 0;
    end;
}

page 50102 WBRRenPage
{
    PageType = Card;
    SourceTable = WBRPC;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Result; Result) { ApplicationArea = All; }
        }
    }

    var
        Result: Text;

    trigger OnOpenPage()
    var
        L: Record "Record Link";
    begin
        Rec."No." := 1;
        Rec.Insert();
        Rec.AddLink('wbr:a', 'A');
        Rec.Rename(2);
        L.SetFilter(URL1, 'wbr:*');
        if L.FindSet() then
            repeat
                Result += Format(L."Record ID") + ' ';
            until L.Next() = 0;
    end;
}
