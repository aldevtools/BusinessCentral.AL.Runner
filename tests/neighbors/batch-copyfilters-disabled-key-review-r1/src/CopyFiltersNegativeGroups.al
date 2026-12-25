// CopyFilters into a record standing in a negative filter group, or from one.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own table
// local object: the filters of the groups of this table are what the tests read
table 73737 "LT CFG Neg"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 73722 "LT CFG Negative Groups"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure TargetMinus2_SourceGroup0()
    begin
        L := '';
        CopyInto(-2, 0, false);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus2_SourceGroup0');
    end;

    [Test]
    procedure TargetMinus2_SourceGroup2()
    begin
        L := '';
        CopyInto(-2, 2, false);
        Assert.AreEqual('group 2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus2_SourceGroup2');
    end;

    [Test]
    procedure TargetMinus2_SourceMinus5()
    begin
        L := '';
        CopyInto(-2, -5, false);
        Assert.AreEqual('group -5 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus2_SourceMinus5');
    end;

    [Test]
    procedure TargetMinus2_SourceMinus2()
    begin
        L := '';
        CopyInto(-2, -2, false);
        Assert.AreEqual('group -2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus2_SourceMinus2');
    end;

    [Test]
    procedure TemporaryTargetMinus2()
    begin
        L := '';
        CopyIntoTemp(-2, 0);
        CopyIntoTemp(-2, 2);
        CopyIntoTemp(-2, -2);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | group 2 count 2 g0 A: 1..3 g2 B: 2..4 | group -2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TemporaryTargetMinus2');
    end;

    [Test]
    procedure TargetMinus3_SourceGroup0()
    begin
        L := '';
        CopyInto(-3, 0, false);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus3_SourceGroup0');
    end;

    [Test]
    procedure TargetMinus3_SourceGroup2()
    begin
        L := '';
        CopyInto(-3, 2, false);
        Assert.AreEqual('group 2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus3_SourceGroup2');
    end;

    [Test]
    procedure TargetMinus3_SourceMinus5()
    begin
        L := '';
        CopyInto(-3, -5, false);
        Assert.AreEqual('group -5 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus3_SourceMinus5');
    end;

    [Test]
    procedure TargetMinus3_SourceMinus3()
    begin
        L := '';
        CopyInto(-3, -3, false);
        Assert.AreEqual('group -3 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus3_SourceMinus3');
    end;

    [Test]
    procedure TemporaryTargetMinus3()
    begin
        L := '';
        CopyIntoTemp(-3, 0);
        CopyIntoTemp(-3, 2);
        CopyIntoTemp(-3, -3);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | group 2 count 2 g0 A: 1..3 g2 B: 2..4 | group -3 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TemporaryTargetMinus3');
    end;

    [Test]
    procedure TargetMinus4_SourceGroup0()
    begin
        L := '';
        CopyInto(-4, 0, false);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus4_SourceGroup0');
    end;

    [Test]
    procedure TargetMinus4_SourceGroup2()
    begin
        L := '';
        CopyInto(-4, 2, false);
        Assert.AreEqual('group 2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus4_SourceGroup2');
    end;

    [Test]
    procedure TargetMinus4_SourceMinus5()
    begin
        L := '';
        CopyInto(-4, -5, false);
        Assert.AreEqual('group -5 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus4_SourceMinus5');
    end;

    [Test]
    procedure TargetMinus4_SourceMinus4()
    begin
        L := '';
        CopyInto(-4, -4, false);
        Assert.AreEqual('group -4 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus4_SourceMinus4');
    end;

    [Test]
    procedure TemporaryTargetMinus4()
    begin
        L := '';
        CopyIntoTemp(-4, 0);
        CopyIntoTemp(-4, 2);
        CopyIntoTemp(-4, -4);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | group 2 count 2 g0 A: 1..3 g2 B: 2..4 | group -4 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TemporaryTargetMinus4');
    end;

    [Test]
    procedure TargetMinus6_SourceGroup0()
    begin
        L := '';
        CopyInto(-6, 0, false);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus6_SourceGroup0');
    end;

    [Test]
    procedure TargetMinus6_SourceGroup2()
    begin
        L := '';
        CopyInto(-6, 2, false);
        Assert.AreEqual('group 2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus6_SourceGroup2');
    end;

    [Test]
    procedure TargetMinus6_SourceMinus5()
    begin
        L := '';
        CopyInto(-6, -5, false);
        Assert.AreEqual('group -5 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus6_SourceMinus5');
    end;

    [Test]
    procedure TargetMinus6_SourceMinus6()
    begin
        L := '';
        CopyInto(-6, -6, false);
        Assert.AreEqual('group -6 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus6_SourceMinus6');
    end;

    [Test]
    procedure TemporaryTargetMinus6()
    begin
        L := '';
        CopyIntoTemp(-6, 0);
        CopyIntoTemp(-6, 2);
        CopyIntoTemp(-6, -6);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | group 2 count 2 g0 A: 1..3 g2 B: 2..4 | group -6 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TemporaryTargetMinus6');
    end;

    [Test]
    procedure TargetMinus100_SourceGroup0()
    begin
        L := '';
        CopyInto(-100, 0, false);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus100_SourceGroup0');
    end;

    [Test]
    procedure TargetMinus100_SourceGroup2()
    begin
        L := '';
        CopyInto(-100, 2, false);
        Assert.AreEqual('group 2 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus100_SourceGroup2');
    end;

    [Test]
    procedure TargetMinus100_SourceMinus5()
    begin
        L := '';
        CopyInto(-100, -5, false);
        Assert.AreEqual('group -5 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus100_SourceMinus5');
    end;

    [Test]
    procedure TargetMinus100_SourceMinus100()
    begin
        L := '';
        CopyInto(-100, -100, false);
        Assert.AreEqual('group -100 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetMinus100_SourceMinus100');
    end;

    [Test]
    procedure TemporaryTargetMinus100()
    begin
        L := '';
        CopyIntoTemp(-100, 0);
        CopyIntoTemp(-100, 2);
        CopyIntoTemp(-100, -100);
        Assert.AreEqual('group 0 count 2 g0 A: 1..3 g2 B: 2..4 | group 2 count 2 g0 A: 1..3 g2 B: 2..4 | group -100 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TemporaryTargetMinus100');
    end;

    [Test]
    procedure TargetGroup0_NegativeSources()
    begin
        L := '';
        CopyInto(0, -2, false);
        CopyInto(0, -3, false);
        CopyInto(0, -100, false);
        Assert.AreEqual('group -2 count 2 g0 A: 1..3 g2 B: 2..4 | group -3 count 2 g0 A: 1..3 g2 B: 2..4 | group -100 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetGroup0_NegativeSources');
    end;

    [Test]
    procedure TargetGroup2_NegativeSources()
    begin
        L := '';
        CopyInto(2, -2, false);
        CopyInto(2, -3, false);
        CopyInto(2, -100, false);
        Assert.AreEqual('group -2 count 2 g0 A: 1..3 g2 B: 2..4 | group -3 count 2 g0 A: 1..3 g2 B: 2..4 | group -100 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetGroup2_NegativeSources');
    end;

    [Test]
    procedure TargetGroup4_NegativeSources()
    begin
        L := '';
        CopyInto(4, -2, false);
        CopyInto(4, -3, false);
        CopyInto(4, -100, false);
        Assert.AreEqual('group -2 count 2 g0 A: 1..3 g2 B: 2..4 | group -3 count 2 g0 A: 1..3 g2 B: 2..4 | group -100 count 2 g0 A: 1..3 g2 B: 2..4 | ', L, 'TargetGroup4_NegativeSources');
    end;

    local procedure CopyInto(TargetGroup: Integer; SourceGroup: Integer; Own: Boolean)
    var
        S: Record "LT CFG Neg";
        T: Record "LT CFG Neg";
    begin
        Fill();
        S.FilterGroup(0);
        S.SetRange(A, 1, 3);
        S.FilterGroup(2);
        S.SetRange(B, 2, 4);
        S.FilterGroup(SourceGroup);
        T.FilterGroup(0);
        T.SetRange(C, 9);
        T.FilterGroup(TargetGroup);
        if Own then
            T.SetRange(D, 4);
        T.CopyFilters(S);
        L += 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        Dump(T);
    end;

    local procedure CopyIntoTemp(TargetGroup: Integer; SourceGroup: Integer)
    var
        S: Record "LT CFG Neg";
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 4 do begin
            T.Id := I; T.A := I; T.B := I; T.C := I; T.D := I; T.Insert();
        end;
        S.FilterGroup(0);
        S.SetRange(A, 1, 3);
        S.FilterGroup(2);
        S.SetRange(B, 2, 4);
        S.FilterGroup(SourceGroup);
        T.FilterGroup(0);
        T.SetRange(C, 9);
        T.FilterGroup(TargetGroup);
        T.CopyFilters(S);
        L += 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        Dump(T);
    end;

    local procedure Dump(var T: Record "LT CFG Neg")
    var
        Groups: List of [Integer];
        G: Integer;
    begin
        Groups.AddRange(-100, -6, -5, -4, -3, -2, -1, 0, 2, 4);
        foreach G in Groups do begin
            T.FilterGroup(G);
            if T.GetFilters() <> '' then
                L += ' g' + Format(G) + ' ' + T.GetFilters();
        end;
        L += ' | ';
    end;

    local procedure Fill()
    var
        R: Record "LT CFG Neg";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 4 do begin
            R.Id := I; R.A := I; R.B := I; R.C := I; R.D := I; R.Insert();
        end;
    end;

    [Test]
    procedure SelfCopy_Minus2_Stored()
    var
        T: Record "LT CFG Neg";
        I: Integer;
    begin
        T.DeleteAll();
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-2);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -2 count 3 g1 D: 3..5', L, 'SelfCopy_Minus2_Stored');
    end;

    [Test]
    procedure SelfCopy_Minus2_Temporary()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-2);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -2 count 3 g1 D: 3..5', L, 'SelfCopy_Minus2_Temporary');
    end;

    [Test]
    procedure SelfCopy_Minus2_Temporary_NoGroup1()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(-2);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        Assert.AreEqual('group -2 count 5', L, 'SelfCopy_Minus2_Temporary_NoGroup1');
    end;

    [Test]
    procedure SelfCopy_Minus5_Stored()
    var
        T: Record "LT CFG Neg";
        I: Integer;
    begin
        T.DeleteAll();
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-5);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -5 count 3 g1 D: 3..5', L, 'SelfCopy_Minus5_Stored');
    end;

    [Test]
    procedure SelfCopy_Minus5_Temporary()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-5);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -5 count 3 g1 D: 3..5', L, 'SelfCopy_Minus5_Temporary');
    end;

    [Test]
    procedure SelfCopy_Minus5_Temporary_NoGroup1()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(-5);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        Assert.AreEqual('group -5 count 5', L, 'SelfCopy_Minus5_Temporary_NoGroup1');
    end;

    [Test]
    procedure SelfCopy_Minus100_Stored()
    var
        T: Record "LT CFG Neg";
        I: Integer;
    begin
        T.DeleteAll();
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-100);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -100 count 3 g1 D: 3..5', L, 'SelfCopy_Minus100_Stored');
    end;

    [Test]
    procedure SelfCopy_Minus100_Temporary()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(1);
        T.SetRange(D, 3, 5);
        T.FilterGroup(-100);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        T.FilterGroup(1);
        T.SetRange(D);
        Assert.AreEqual('group -100 count 3 g1 D: 3..5', L, 'SelfCopy_Minus100_Temporary');
    end;

    [Test]
    procedure SelfCopy_Minus100_Temporary_NoGroup1()
    var
        T: Record "LT CFG Neg" temporary;
        I: Integer;
    begin
        for I := 1 to 5 do begin
            T.Id := I; T.A := I; T.B := I; T.D := I; T.Insert();
        end;
        T.SetRange(A, 1, 3);
        T.FilterGroup(2);
        T.SetRange(B, 2, 4);
        T.FilterGroup(-100);
        T.CopyFilters(T);
        L := 'group ' + Format(T.FilterGroup()) + ' count ' + Format(T.Count());
        foreach I in SelfGroups() do begin
            T.FilterGroup(I);
            if T.GetFilters() <> '' then
                L += ' g' + Format(I) + ' ' + T.GetFilters();
        end;
        Assert.AreEqual('group -100 count 5', L, 'SelfCopy_Minus100_Temporary_NoGroup1');
    end;

    local procedure SelfGroups() G: List of [Integer]
    begin
        G.AddRange(-100, -6, -5, -4, -3, -2, -1, 0, 1, 2, 4);
    end;
}
