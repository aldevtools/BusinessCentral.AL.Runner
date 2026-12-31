// Review round 3: the field types, flows and writers of cells U, T, S and H (issue 12500).
table 79867 "NB G1 Wide"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Cd; Code[10]) { }
        field(4; Grp; Code[10]) { }
        field(5; Big; BigInteger) { }
        field(6; Tm; Time) { }
        field(7; DF; DateFormula) { }
        field(8; FMax; Integer) { FieldClass = FlowField; CalcFormula = max("NB G1 Parent".Kind where(Id = field(Id))); }
        field(9; FAvg; Integer) { FieldClass = FlowField; CalcFormula = average("NB G1 Parent".Kind where(Id = field(Id))); }
        field(10; FOwn; Integer) { FieldClass = FlowField; CalcFormula = count("NB G1 Wide" where(Grp = field(Grp))); }
        field(11; FCnt; Integer) { FieldClass = FlowField; CalcFormula = count("NB G1 Parent" where(Id = field(Id))); }
    }
    keys { key(PK; Id) { } }
}

codeunit 79868 "NB G1 Review Three Tests"
{
    Subtype = Test;

    [Test]
    procedure View_BigSetAfterViewSet()
    var
        S: Record "NB G1 Wide";
    begin
        S.SetRange(Big, 500);
        SecondView(S.GetView(false));
    end;

    [Test]
    procedure View_TimeSetAfterViewSet()
    var
        S: Record "NB G1 Wide";
    begin
        S.SetRange(Tm, 120000T);
        SecondView(S.GetView(false));
    end;

    [Test]
    procedure View_DateFormulaSetAfterViewSet()
    var
        S: Record "NB G1 Wide";
        D: DateFormula;
    begin
        Evaluate(D, '<1D>');
        S.SetRange(DF, D);
        SecondView(S.GetView(false));
    end;

    [Test]
    procedure SetFilter_OwnCountSetAfterViewSet()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
    begin
        ViewTag(A);
        B.FilterGroup(1);
        B.SetFilter(FOwn, '>1');
        B.FilterGroup(0);
        Check(Format(C.Count()), '2');
        Check(Format(A.Count()), '2');
        TakeBack();
    end;

    [Test]
    procedure SetRange_BigAfterViewSet_CountOnly()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
    begin
        ViewTag(A);
        B.FilterGroup(1);
        B.SetRange(Big, 500);
        B.FilterGroup(0);
        Check(Format(C.Count()), '2');
        TakeBack();
    end;

    [Test]
    procedure Truncate_BigSet()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
    begin
        Fill();
        A.FilterGroup(1);
        A.SetRange(Big, 500);
        A.FilterGroup(0);
        B.Truncate();
        TakeBack();
        Check(Format(B.Count()), '3');
    end;

    [Test]
    procedure Truncate_MaxSet_Error()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
    begin
        Fill();
        A.FilterGroup(1);
        A.SetRange(FMax, 30);
        A.FilterGroup(0);
        asserterror B.Truncate();
        Check(GetLastErrorText(), 'Truncate does not support filters on FlowFields.');
        TakeBack();
    end;

    [Test]
    procedure Truncate_AverageSet_Error()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
    begin
        Fill();
        A.FilterGroup(1);
        A.SetRange(FAvg, 30);
        A.FilterGroup(0);
        asserterror B.Truncate();
        Check(GetLastErrorText(), 'Truncate does not support filters on FlowFields.');
        TakeBack();
    end;

    [Test]
    procedure Truncate_StoredAndCountSet_Error()
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
    begin
        ViewTag(A);
        B.FilterGroup(1);
        B.SetRange(FCnt, 1);
        B.FilterGroup(0);
        asserterror C.Truncate();
        Check(GetLastErrorText(), 'Truncate does not support filters on FlowFields.');
        TakeBack();
    end;

    [Test]
    procedure Temporary_SetRangeClearsTheSet()
    var
        A: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
        T: Record "NB G1 Wide" temporary;
    begin
        Fill();
        ViewTag(A);
        T.FilterGroup(1);
        T.SetRange(Tag);
        Check(Format(C.Count()), '6');
        TakeBack();
    end;

    [Test]
    procedure Temporary_NotBlankCodeMerges()
    var
        A: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
        T: Record "NB G1 Wide" temporary;
    begin
        Fill();
        ViewTag(A);
        T.FilterGroup(1);
        T.SetFilter(Cd, '<>@');
        Check(Format(T.Count()), '0');
        Check(Format(C.Count()), '3');
        TakeBack();
    end;

    local procedure ViewTag(var A: Record "NB G1 Wide")
    begin
        Fill();
        A.FilterGroup(1);
        A.SetView('where(Tag=filter(1))');
        A.FilterGroup(0);
    end;

    // a second view in group 1 on another variable: both filters are in the set (cells U_SV)
    local procedure SecondView(View: Text)
    var
        A: Record "NB G1 Wide";
        B: Record "NB G1 Wide";
        C: Record "NB G1 Wide";
    begin
        ViewTag(A);
        B.FilterGroup(1);
        B.SetView(View);
        B.FilterGroup(0);
        Check(Format(C.Count()), '2');
        Check(Format(A.Count()), '2');
        TakeBack();
    end;

    // rows 2, 3 and 4 hold 500, 12:00, 1D and a parent of kind 30; Tag is 1 on rows 1 to 3
    local procedure Fill()
    var
        R: Record "NB G1 Wide";
        P: Record "NB G1 Parent";
        I: Integer;
    begin
        TakeBack();
        R.DeleteAll();
        P.DeleteAll();
        for I := 1 to 6 do begin
            R.Init();
            R.Id := I;
            R.Tag := (I + 2) div 3;
            R.Cd := 'C' + Format(I);
            R.Grp := 'Y' + Format(I);
            R.Big := 100;
            R.Tm := 080000T;
            Evaluate(R.DF, '<1W>');
            P.Id := I;
            P.Kind := 1;
            if I in [2, 3, 4] then begin
                R.Grp := 'X';
                R.Big := 500;
                R.Tm := 120000T;
                Evaluate(R.DF, '<1D>');
                P.Kind := 30;
            end;
            R.Insert();
            P.Insert();
        end;
    end;

    local procedure TakeBack()
    var
        X: Record "NB G1 Wide";
    begin
        X.FilterGroup(1);
        X.SetRange(Id);
        X.SetRange(Tag);
        X.SetRange(Cd);
        X.SetRange(Big);
        X.SetRange(Tm);
        X.SetRange(DF);
        X.SetRange(FMax);
        X.SetRange(FAvg);
        X.SetRange(FOwn);
        X.SetRange(FCnt);
        X.FilterGroup(0);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2.', Expected, Actual);
    end;
}
