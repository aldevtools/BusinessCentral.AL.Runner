codeunit 79700 "FRC Tests"
{
    // The values, filters and row counts are the measurement of al-runner issue 12244.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(Values: Text)
    var
        R: Record "FRC Row";
        Look: Record "FRC Look";
        V: Text;
    begin
        R.DeleteAll();
        Look.DeleteAll();
        foreach V in Values.Split('|') do begin
            R.Init();
            R."Code" := CopyStr(V, 1, 20);
            if not R.Get(R."Code") then begin
                R.C := R."Code";
                R.T := CopyStr(V, 1, 50);
                R.Insert();
                Look."Code" := R."Code";
                Look.C := R.C;
                Look.Insert();
            end;
        end;
    end;

    local procedure SeedAll()
    begin
        Seed('A|A.1|A-1|A_1|A 1|A1|Ä1|Á1|À1|AA|AB|AC|Ab|Ä|E|É1|E1|F|N|Ñ1|O|Ö1|P|SS|ß|Å1|Ø1|Z|Z1|1|10|9');
    end;

    local procedure Same(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure CheckOrder(var R: Record "FRC Row"; Fld: Integer)
    var
        Got: Text;
    begin
        R.Reset();
        SetKey(R, Fld);
        if R.FindSet() then
            repeat
                Got += R."Code" + '|';
            until R.Next() = 0;
        Same('order', Got, '1|10|9|A|Ä|A 1|A.1|A_1|A1|A-1|Á1|À1|Ä1|Å1|AA|AB|AC|E|E1|É1|F|N|Ñ1|O|Ö1|Ø1|P|ß|SS|Z|Z1|');
    end;

    local procedure SetKey(var R: Record "FRC Row"; Fld: Integer)
    begin
        case Fld of
            2:
                R.SetCurrentKey(C);
            3:
                R.SetCurrentKey(T);
            else
                R.SetCurrentKey("Code");
        end;
    end;

    local procedure CheckFilters(var R: Record "FRC Row"; Fld: Integer)
    var
        Filters: List of [Text];
        Counts: List of [Text];
        I: Integer;
    begin
        Filters := 'A.1..AB|A1..AB|A..AB|..AB|A.1..|<AB|<=AB|>AB|>=AB|<Ä1|<=Ä1|>Ä1|>=Ä1|Ä1..Ä1|..Ä|Ä..|A..B|E..F|N..O|O..P|Z..|..Z|1..9|A-1..A_1'.Split('|');
        Counts := '10|8|13|16|25|15|16|15|16|12|13|18|19|1|5|27|14|4|3|4|2|30|3|0'.Split('|');
        for I := 1 to Filters.Count() do begin
            R.Reset();
            SetKey(R, Fld);
            case Fld of
                1:
                    R.SetFilter("Code", Filters.Get(I));
                2:
                    R.SetFilter(C, Filters.Get(I));
                3:
                    R.SetFilter(T, Filters.Get(I));
                4:
                    R.SetFilter(LookupC, Filters.Get(I));
            end;
            Same(Filters.Get(I), Format(R.Count()), Counts.Get(I));
        end;
    end;

    local procedure CheckStored(Fld: Integer)
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        CheckFilters(R, Fld);
    end;

    local procedure FillTemp(var TempR: Record "FRC Row" temporary)
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        R.FindSet();
        repeat
            TempR := R;
            TempR.Insert();
        until R.Next() = 0;
    end;

    [Test]
    procedure Order_Stored_PkCode()
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        CheckOrder(R, 1);
    end;

    [Test]
    procedure Order_Stored_Code()
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        CheckOrder(R, 2);
    end;

    [Test]
    procedure Order_Stored_Text()
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        CheckOrder(R, 3);
    end;

    [Test]
    procedure Order_Temporary_Text()
    var
        TempR: Record "FRC Row" temporary;
    begin
        FillTemp(TempR);
        CheckOrder(TempR, 3);
    end;

    [Test]
    procedure Filters_PkCode()
    begin
        CheckStored(1);
    end;

    [Test]
    procedure Filters_Code()
    begin
        CheckStored(2);
    end;

    [Test]
    procedure Filters_Text()
    begin
        CheckStored(3);
    end;

    [Test]
    procedure Filters_LookupFlowFieldCode()
    begin
        CheckStored(4);
    end;

    [Test]
    procedure Filters_Temporary_PkCode()
    var
        TempR: Record "FRC Row" temporary;
    begin
        FillTemp(TempR);
        CheckFilters(TempR, 1);
    end;

    [Test]
    procedure Filters_Temporary_Code()
    var
        TempR: Record "FRC Row" temporary;
    begin
        FillTemp(TempR);
        CheckFilters(TempR, 2);
    end;

    [Test]
    procedure SetRange_Code()
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        R.SetRange(C, 'A.1', 'AB');
        Same('count', Format(R.Count()), '10');
    end;

    [Test]
    procedure FilterGroup_Code()
    var
        R: Record "FRC Row";
    begin
        SeedAll();
        R.FilterGroup(2);
        R.SetFilter(C, 'A.1..AB');
        R.FilterGroup(0);
        Same('count', Format(R.Count()), '10');
    end;

    [Test]
    procedure FlowFilter_Code()
    var
        H: Record "FRC Head";
    begin
        SeedAll();
        H.SetFilter(FlowFilterC, 'A.1..AB');
        H.CalcFields(CntFlow);
        Same('count', Format(H.CntFlow), '10');
    end;

    local procedure QueryCount(OnText: Boolean): Text
    var
        Q: Query "FRC Query";
        N: Integer;
    begin
        SeedAll();
        if OnText then
            Q.SetFilter(FT, 'A.1..AB')
        else
            Q.SetFilter(FC, 'A.1..AB');
        Q.Open();
        while Q.Read() do
            N += 1;
        Q.Close();
        exit(Format(N));
    end;

    [Test]
    procedure QueryFilter_Code()
    begin
        Same('count', QueryCount(false), '10');
    end;

    [Test]
    procedure QueryFilter_Text()
    begin
        Same('count', QueryCount(true), '10');
    end;

    [Test]
    procedure RangeUToV_CodeHoldsUmlautU()
    var
        R: Record "FRC Row";
    begin
        // Measured key order of a Code: U Ú Ù Û Ü U1 Ú1 Ù1 Û1 Ü1 V.
        Seed('U|Ü1|V');
        R.SetFilter(C, 'U..V');
        Same('count', Format(R.Count()), '3');
    end;

    [Test]
    procedure RangeSharpS_CodeBoundKeepsSharpS()
    var
        R: Record "FRC Row";
    begin
        // A Code holds `ß` as `ß`, so a range bound does too; `SS` is another value.
        Seed('ß|SS');
        R.SetFilter(C, 'ß..ß');
        Same('count', Format(R.Count()), '1');
        R.FindFirst();
        Same('value', R.C, 'ß');
    end;

    [Test]
    procedure Operator_AccentsStayRefused()
    var
        A: Text;
        B: Text;
    begin
        A := 'Á1';
        B := 'À1';
        if A < B then
            exit;
        Error('not less');
    end;
}
