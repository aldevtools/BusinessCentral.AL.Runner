// CopyFilters between records standing in filter groups 0, 1, 2, 4 and -5. Tables that set group 1 are used by one test only, because group 1 filters stay for the session.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own tables
table 73719 "LT CFG Grp"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73721 "LT CFG Grp 50120"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73722 "LT CFG Grp 50121"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73723 "LT CFG Grp 50122"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73724 "LT CFG Grp 50123"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73725 "LT CFG Grp 50124"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73726 "LT CFG Grp 50125"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73727 "LT CFG Grp 50126"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73728 "LT CFG Grp 50127"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73729 "LT CFG Grp 50128"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 73730 "LT CFG Grp 50129"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 73715 "LT CFG Group Cells"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure SrcG1_TgtG1()
    begin
        L := '';
        Run_SrcG1_TgtG1();
        Assert.AreEqual('before U at 0 [1: A: 1, D: 4] | T at 1 [0: B: 2] [1: A: 1, D: 4] [4: C: 3] | S at 1 [0: B: 2] [1: A: 1, D: 4] [4: C: 3] | U at 0 [1: A: 1, D: 4] | T.SetRange(G,7) T at 1 [0: B: 2] [1: A: 1, D: 4, G: 7] [4: C: 3] | U at 0 [1: A: 1, D: 4, G: 7]', L, 'SrcG1_TgtG1');
    end;

    [Test]
    procedure SrcG1_TgtG2()
    begin
        L := '';
        Run_SrcG1_TgtG2();
        Assert.AreEqual('before U at 0 [1: A: 1] | T at 1 [0: B: 2] [1: A: 1] [4: C: 3] | S at 1 [0: B: 2] [1: A: 1] [4: C: 3] | U at 0 [1: A: 1] | T.SetRange(G,7) T at 1 [0: B: 2] [1: A: 1, G: 7] [4: C: 3] | U at 0 [1: A: 1, G: 7]', L, 'SrcG1_TgtG2');
    end;

    [Test]
    procedure SrcG1_TgtG4()
    begin
        L := '';
        Run_SrcG1_TgtG4();
        Assert.AreEqual('before U at 0 [1: A: 1] | T at 1 [0: B: 2] [1: A: 1] [4: C: 3] | S at 1 [0: B: 2] [1: A: 1] [4: C: 3] | U at 0 [1: A: 1] | T.SetRange(G,7) T at 1 [0: B: 2] [1: A: 1, G: 7] [4: C: 3] | U at 0 [1: A: 1, G: 7]', L, 'SrcG1_TgtG4');
    end;

    [Test]
    procedure SrcG1_TgtGm5()
    begin
        L := '';
        Run_SrcG1_TgtGm5();
        Assert.AreEqual('before U at 0 [1: A: 1] | T at 1 [0: B: 2] [1: A: 1] [4: C: 3] | S at 1 [0: B: 2] [1: A: 1] [4: C: 3] | U at 0 [1: A: 1] | T.SetRange(G,7) T at 1 [0: B: 2] [1: A: 1, G: 7] [4: C: 3] | U at 0 [1: A: 1, G: 7]', L, 'SrcG1_TgtGm5');
    end;

    [Test]
    procedure SrcG2_TgtG1()
    begin
        L := '';
        Run_SrcG2_TgtG1();
        Assert.AreEqual('before U at 0 [1: D: 4] | T at 2 [0: B: 2] [1: D: 4] [2: A: 1] [4: C: 3] | S at 2 [0: B: 2] [1: D: 4] [2: A: 1] [4: C: 3] | U at 0 [1: D: 4] | T.SetRange(G,7) T at 2 [0: B: 2] [1: D: 4] [2: A: 1, G: 7] [4: C: 3] | U at 0 [1: D: 4]', L, 'SrcG2_TgtG1');
    end;

    [Test]
    procedure SrcG2_TgtG2()
    begin
        L := '';
        Run_SrcG2_TgtG2();
        Assert.AreEqual('before U at 0 | T at 2 [0: B: 2] [2: A: 1] [4: C: 3] | S at 2 [0: B: 2] [2: A: 1] [4: C: 3] | U at 0 | T.SetRange(G,7) T at 2 [0: B: 2] [2: A: 1, G: 7] [4: C: 3] | U at 0', L, 'SrcG2_TgtG2');
    end;

    [Test]
    procedure SrcG2_TgtG4()
    begin
        L := '';
        Run_SrcG2_TgtG4();
        Assert.AreEqual('before U at 0 | T at 2 [0: B: 2] [2: A: 1] [4: C: 3] | S at 2 [0: B: 2] [2: A: 1] [4: C: 3] | U at 0 | T.SetRange(G,7) T at 2 [0: B: 2] [2: A: 1, G: 7] [4: C: 3] | U at 0', L, 'SrcG2_TgtG4');
    end;

    [Test]
    procedure SrcG2_TgtGm5()
    begin
        L := '';
        Run_SrcG2_TgtGm5();
        Assert.AreEqual('before U at 0 | T at 2 [0: B: 2] [2: A: 1] [4: C: 3] | S at 2 [0: B: 2] [2: A: 1] [4: C: 3] | U at 0 | T.SetRange(G,7) T at 2 [0: B: 2] [2: A: 1, G: 7] [4: C: 3] | U at 0', L, 'SrcG2_TgtGm5');
    end;

    [Test]
    procedure SrcG4_TgtG1()
    begin
        L := '';
        Run_SrcG4_TgtG1();
        Assert.AreEqual('before U at 0 [1: D: 4] | T at 4 [0: B: 2] [1: D: 4] [2: C: 3] [4: A: 1] | S at 4 [0: B: 2] [1: D: 4] [2: C: 3] [4: A: 1] | U at 0 [1: D: 4] | T.SetRange(G,7) T at 4 [0: B: 2] [1: D: 4] [2: C: 3] [4: A: 1, G: 7] | U at 0 [1: D: 4]', L, 'SrcG4_TgtG1');
    end;

    [Test]
    procedure SrcG4_TgtG2()
    begin
        L := '';
        Run_SrcG4_TgtG2();
        Assert.AreEqual('before U at 0 | T at 4 [0: B: 2] [2: C: 3] [4: A: 1] | S at 4 [0: B: 2] [2: C: 3] [4: A: 1] | U at 0 | T.SetRange(G,7) T at 4 [0: B: 2] [2: C: 3] [4: A: 1, G: 7] | U at 0', L, 'SrcG4_TgtG2');
    end;

    [Test]
    procedure SrcG4_TgtG4()
    begin
        L := '';
        Run_SrcG4_TgtG4();
        Assert.AreEqual('before U at 0 | T at 4 [0: B: 2] [2: C: 3] [4: A: 1] | S at 4 [0: B: 2] [2: C: 3] [4: A: 1] | U at 0 | T.SetRange(G,7) T at 4 [0: B: 2] [2: C: 3] [4: A: 1, G: 7] | U at 0', L, 'SrcG4_TgtG4');
    end;

    [Test]
    procedure SrcG4_TgtGm5()
    begin
        L := '';
        Run_SrcG4_TgtGm5();
        Assert.AreEqual('before U at 0 | T at 4 [0: B: 2] [2: C: 3] [4: A: 1] | S at 4 [0: B: 2] [2: C: 3] [4: A: 1] | U at 0 | T.SetRange(G,7) T at 4 [0: B: 2] [2: C: 3] [4: A: 1, G: 7] | U at 0', L, 'SrcG4_TgtGm5');
    end;

    [Test]
    procedure SrcGm5_TgtG1()
    begin
        L := '';
        Run_SrcGm5_TgtG1();
        Assert.AreEqual('before U at 0 [1: D: 4] | T at -5 [-5: A: 1] [0: B: 2] [1: D: 4] [4: C: 3] | S at -5 [-5: A: 1] [0: B: 2] [1: D: 4] [4: C: 3] | U at 0 [1: D: 4] | T.SetRange(G,7) T at -5 [-5: A: 1, G: 7] [0: B: 2] [1: D: 4] [4: C: 3] | U at 0 [1: D: 4]', L, 'SrcGm5_TgtG1');
    end;

    [Test]
    procedure SrcGm5_TgtG2()
    begin
        L := '';
        Run_SrcGm5_TgtG2();
        Assert.AreEqual('before U at 0 | T at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | S at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | U at 0 | T.SetRange(G,7) T at -5 [-5: A: 1, G: 7] [0: B: 2] [4: C: 3] | U at 0', L, 'SrcGm5_TgtG2');
    end;

    [Test]
    procedure SrcGm5_TgtG4()
    begin
        L := '';
        Run_SrcGm5_TgtG4();
        Assert.AreEqual('before U at 0 | T at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | S at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | U at 0 | T.SetRange(G,7) T at -5 [-5: A: 1, G: 7] [0: B: 2] [4: C: 3] | U at 0', L, 'SrcGm5_TgtG4');
    end;

    [Test]
    procedure SrcGm5_TgtGm5()
    begin
        L := '';
        Run_SrcGm5_TgtGm5();
        Assert.AreEqual('before U at 0 | T at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | S at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | U at 0 | T.SetRange(G,7) T at -5 [-5: A: 1, G: 7] [0: B: 2] [4: C: 3] | U at 0', L, 'SrcGm5_TgtGm5');
    end;

    [Test]
    procedure SrcG1_TgtG0()
    begin
        L := '';
        Run_SrcG1_TgtG0();
        Assert.AreEqual('before U at 0 [1: A: 1] | T at 1 [0: B: 2] [1: A: 1] [4: C: 3] | S at 1 [0: B: 2] [1: A: 1] [4: C: 3] | U at 0 [1: A: 1] | T.SetRange(G,7) T at 1 [0: B: 2] [1: A: 1, G: 7] [4: C: 3] | U at 0 [1: A: 1, G: 7]', L, 'SrcG1_TgtG0');
    end;

    [Test]
    procedure SrcGm5_TgtG0()
    begin
        L := '';
        Run_SrcGm5_TgtG0();
        Assert.AreEqual('before U at 0 | T at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | S at -5 [-5: A: 1] [0: B: 2] [4: C: 3] | U at 0 | T.SetRange(G,7) T at -5 [-5: A: 1, G: 7] [0: B: 2] [4: C: 3] | U at 0', L, 'SrcGm5_TgtG0');
    end;

    [Test]
    procedure SrcG0_TgtG1()
    begin
        L := '';
        Run_SrcG0_TgtG1();
        Assert.AreEqual('before U at 0 [1: D: 4] | T at 0 [0: A: 1] [1: D: 4] [4: C: 3] | S at 0 [0: A: 1] [1: D: 4] [4: C: 3] | U at 0 [1: D: 4] | T.SetRange(G,7) T at 0 [0: A: 1, G: 7] [1: D: 4] [4: C: 3] | U at 0 [1: D: 4]', L, 'SrcG0_TgtG1');
    end;

    [Test]
    procedure SrcG0_TgtGm5()
    begin
        L := '';
        Run_SrcG0_TgtGm5();
        Assert.AreEqual('before U at 0 | T at 0 [0: A: 1] [4: C: 3] | S at 0 [0: A: 1] [4: C: 3] | U at 0 | T.SetRange(G,7) T at 0 [0: A: 1, G: 7] [4: C: 3] | U at 0', L, 'SrcG0_TgtGm5');
    end;

    [Test]
    procedure SrcG0_TgtG0()
    begin
        L := '';
        Run_SrcG0_TgtG0();
        Assert.AreEqual('before U at 0 | T at 0 [0: A: 1] [4: C: 3] | S at 0 [0: A: 1] [4: C: 3] | U at 0 | T.SetRange(G,7) T at 0 [0: A: 1, G: 7] [4: C: 3] | U at 0', L, 'SrcG0_TgtG0');
    end;

    [Test]
    procedure SameField_G2_G4_Both0()
    begin
        L := '';
        Run_SameField_G2_G4_Both0();
        Assert.AreEqual('before U at 0 | T at 0 [2: A: 1] | S at 0 [2: A: 1] | U at 0 | T.SetRange(G,7) T at 0 [0: G: 7] [2: A: 1] | U at 0', L, 'SameField_G2_G4_Both0');
    end;

    [Test]
    procedure EmptySource_G2_TgtG4()
    begin
        L := '';
        Run_EmptySource_G2_TgtG4();
        Assert.AreEqual('before U at 0 | T at 2 | S at 2 | U at 0 | T.SetRange(G,7) T at 2 [2: G: 7] | U at 0', L, 'EmptySource_G2_TgtG4');
    end;

    [Test]
    procedure EmptySource_G0_TgtG0()
    begin
        L := '';
        Run_EmptySource_G0_TgtG0();
        Assert.AreEqual('before U at 0 | T at 0 | S at 0 | U at 0 | T.SetRange(G,7) T at 0 [0: G: 7] | U at 0', L, 'EmptySource_G0_TgtG0');
    end;

    [Test]
    procedure EmptySource_G1_TgtG0()
    begin
        L := '';
        Run_EmptySource_G1_TgtG0();
        Assert.AreEqual('before U at 0 | T at 1 | S at 1 | U at 0 | T.SetRange(G,7) T at 1 [1: G: 7] | U at 0 [1: G: 7]', L, 'EmptySource_G1_TgtG0');
    end;

    local procedure Run_SrcG1_TgtG1()
    var
        S: Record "LT CFG Grp 50120";
        T: Record "LT CFG Grp 50120";
        U: Record "LT CFG Grp 50120";
    begin
        U.DeleteAll();
        S.FilterGroup(1); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(1);
        T.FilterGroup(1); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(1);
        L += 'before U ' + Dump_SrcG1_TgtG1(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG1_TgtG1(T) + ' | S ' + Dump_SrcG1_TgtG1(S) + ' | U ' + Dump_SrcG1_TgtG1(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG1_TgtG1(T) + ' | U ' + Dump_SrcG1_TgtG1(U);
    end;

    local procedure Dump_SrcG1_TgtG1(var R: Record "LT CFG Grp 50120") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG1_TgtG2()
    var
        S: Record "LT CFG Grp 50121";
        T: Record "LT CFG Grp 50121";
        U: Record "LT CFG Grp 50121";
    begin
        U.DeleteAll();
        S.FilterGroup(1); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(1);
        T.FilterGroup(2); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(2);
        L += 'before U ' + Dump_SrcG1_TgtG2(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG1_TgtG2(T) + ' | S ' + Dump_SrcG1_TgtG2(S) + ' | U ' + Dump_SrcG1_TgtG2(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG1_TgtG2(T) + ' | U ' + Dump_SrcG1_TgtG2(U);
    end;

    local procedure Dump_SrcG1_TgtG2(var R: Record "LT CFG Grp 50121") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG1_TgtG4()
    var
        S: Record "LT CFG Grp 50122";
        T: Record "LT CFG Grp 50122";
        U: Record "LT CFG Grp 50122";
    begin
        U.DeleteAll();
        S.FilterGroup(1); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(1);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(4);
        L += 'before U ' + Dump_SrcG1_TgtG4(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG1_TgtG4(T) + ' | S ' + Dump_SrcG1_TgtG4(S) + ' | U ' + Dump_SrcG1_TgtG4(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG1_TgtG4(T) + ' | U ' + Dump_SrcG1_TgtG4(U);
    end;

    local procedure Dump_SrcG1_TgtG4(var R: Record "LT CFG Grp 50122") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG1_TgtGm5()
    var
        S: Record "LT CFG Grp 50123";
        T: Record "LT CFG Grp 50123";
        U: Record "LT CFG Grp 50123";
    begin
        U.DeleteAll();
        S.FilterGroup(1); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(1);
        T.FilterGroup(-5); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(-5);
        L += 'before U ' + Dump_SrcG1_TgtGm5(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG1_TgtGm5(T) + ' | S ' + Dump_SrcG1_TgtGm5(S) + ' | U ' + Dump_SrcG1_TgtGm5(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG1_TgtGm5(T) + ' | U ' + Dump_SrcG1_TgtGm5(U);
    end;

    local procedure Dump_SrcG1_TgtGm5(var R: Record "LT CFG Grp 50123") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG2_TgtG1()
    var
        S: Record "LT CFG Grp 50124";
        T: Record "LT CFG Grp 50124";
        U: Record "LT CFG Grp 50124";
    begin
        U.DeleteAll();
        S.FilterGroup(2); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(2);
        T.FilterGroup(1); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(1);
        L += 'before U ' + Dump_SrcG2_TgtG1(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG2_TgtG1(T) + ' | S ' + Dump_SrcG2_TgtG1(S) + ' | U ' + Dump_SrcG2_TgtG1(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG2_TgtG1(T) + ' | U ' + Dump_SrcG2_TgtG1(U);
    end;

    local procedure Dump_SrcG2_TgtG1(var R: Record "LT CFG Grp 50124") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG2_TgtG2()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(2); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(2);
        T.FilterGroup(2); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(2);
        L += 'before U ' + Dump_SrcG2_TgtG2(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG2_TgtG2(T) + ' | S ' + Dump_SrcG2_TgtG2(S) + ' | U ' + Dump_SrcG2_TgtG2(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG2_TgtG2(T) + ' | U ' + Dump_SrcG2_TgtG2(U);
    end;

    local procedure Dump_SrcG2_TgtG2(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG2_TgtG4()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(2); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(2);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(4);
        L += 'before U ' + Dump_SrcG2_TgtG4(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG2_TgtG4(T) + ' | S ' + Dump_SrcG2_TgtG4(S) + ' | U ' + Dump_SrcG2_TgtG4(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG2_TgtG4(T) + ' | U ' + Dump_SrcG2_TgtG4(U);
    end;

    local procedure Dump_SrcG2_TgtG4(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG2_TgtGm5()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(2); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(2);
        T.FilterGroup(-5); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(-5);
        L += 'before U ' + Dump_SrcG2_TgtGm5(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG2_TgtGm5(T) + ' | S ' + Dump_SrcG2_TgtGm5(S) + ' | U ' + Dump_SrcG2_TgtGm5(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG2_TgtGm5(T) + ' | U ' + Dump_SrcG2_TgtGm5(U);
    end;

    local procedure Dump_SrcG2_TgtGm5(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG4_TgtG1()
    var
        S: Record "LT CFG Grp 50125";
        T: Record "LT CFG Grp 50125";
        U: Record "LT CFG Grp 50125";
    begin
        U.DeleteAll();
        S.FilterGroup(4); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(2); S.SetRange(C, 3);
        S.FilterGroup(4);
        T.FilterGroup(1); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(1);
        L += 'before U ' + Dump_SrcG4_TgtG1(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG4_TgtG1(T) + ' | S ' + Dump_SrcG4_TgtG1(S) + ' | U ' + Dump_SrcG4_TgtG1(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG4_TgtG1(T) + ' | U ' + Dump_SrcG4_TgtG1(U);
    end;

    local procedure Dump_SrcG4_TgtG1(var R: Record "LT CFG Grp 50125") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG4_TgtG2()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(4); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(2); S.SetRange(C, 3);
        S.FilterGroup(4);
        T.FilterGroup(2); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(2);
        L += 'before U ' + Dump_SrcG4_TgtG2(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG4_TgtG2(T) + ' | S ' + Dump_SrcG4_TgtG2(S) + ' | U ' + Dump_SrcG4_TgtG2(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG4_TgtG2(T) + ' | U ' + Dump_SrcG4_TgtG2(U);
    end;

    local procedure Dump_SrcG4_TgtG2(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG4_TgtG4()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(4); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(2); S.SetRange(C, 3);
        S.FilterGroup(4);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(4);
        L += 'before U ' + Dump_SrcG4_TgtG4(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG4_TgtG4(T) + ' | S ' + Dump_SrcG4_TgtG4(S) + ' | U ' + Dump_SrcG4_TgtG4(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG4_TgtG4(T) + ' | U ' + Dump_SrcG4_TgtG4(U);
    end;

    local procedure Dump_SrcG4_TgtG4(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG4_TgtGm5()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(4); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(2); S.SetRange(C, 3);
        S.FilterGroup(4);
        T.FilterGroup(-5); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(-5);
        L += 'before U ' + Dump_SrcG4_TgtGm5(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG4_TgtGm5(T) + ' | S ' + Dump_SrcG4_TgtGm5(S) + ' | U ' + Dump_SrcG4_TgtGm5(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG4_TgtGm5(T) + ' | U ' + Dump_SrcG4_TgtGm5(U);
    end;

    local procedure Dump_SrcG4_TgtGm5(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcGm5_TgtG1()
    var
        S: Record "LT CFG Grp 50126";
        T: Record "LT CFG Grp 50126";
        U: Record "LT CFG Grp 50126";
    begin
        U.DeleteAll();
        S.FilterGroup(-5); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(-5);
        T.FilterGroup(1); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(1);
        L += 'before U ' + Dump_SrcGm5_TgtG1(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcGm5_TgtG1(T) + ' | S ' + Dump_SrcGm5_TgtG1(S) + ' | U ' + Dump_SrcGm5_TgtG1(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcGm5_TgtG1(T) + ' | U ' + Dump_SrcGm5_TgtG1(U);
    end;

    local procedure Dump_SrcGm5_TgtG1(var R: Record "LT CFG Grp 50126") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcGm5_TgtG2()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(-5); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(-5);
        T.FilterGroup(2); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(2);
        L += 'before U ' + Dump_SrcGm5_TgtG2(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcGm5_TgtG2(T) + ' | S ' + Dump_SrcGm5_TgtG2(S) + ' | U ' + Dump_SrcGm5_TgtG2(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcGm5_TgtG2(T) + ' | U ' + Dump_SrcGm5_TgtG2(U);
    end;

    local procedure Dump_SrcGm5_TgtG2(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcGm5_TgtG4()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(-5); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(-5);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(4);
        L += 'before U ' + Dump_SrcGm5_TgtG4(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcGm5_TgtG4(T) + ' | S ' + Dump_SrcGm5_TgtG4(S) + ' | U ' + Dump_SrcGm5_TgtG4(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcGm5_TgtG4(T) + ' | U ' + Dump_SrcGm5_TgtG4(U);
    end;

    local procedure Dump_SrcGm5_TgtG4(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcGm5_TgtGm5()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(-5); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(-5);
        T.FilterGroup(-5); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(-5);
        L += 'before U ' + Dump_SrcGm5_TgtGm5(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcGm5_TgtGm5(T) + ' | S ' + Dump_SrcGm5_TgtGm5(S) + ' | U ' + Dump_SrcGm5_TgtGm5(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcGm5_TgtGm5(T) + ' | U ' + Dump_SrcGm5_TgtGm5(U);
    end;

    local procedure Dump_SrcGm5_TgtGm5(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG1_TgtG0()
    var
        S: Record "LT CFG Grp 50127";
        T: Record "LT CFG Grp 50127";
        U: Record "LT CFG Grp 50127";
    begin
        U.DeleteAll();
        S.FilterGroup(1); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(1);
        T.FilterGroup(0); T.SetRange(D, 4);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(0);
        L += 'before U ' + Dump_SrcG1_TgtG0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG1_TgtG0(T) + ' | S ' + Dump_SrcG1_TgtG0(S) + ' | U ' + Dump_SrcG1_TgtG0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG1_TgtG0(T) + ' | U ' + Dump_SrcG1_TgtG0(U);
    end;

    local procedure Dump_SrcG1_TgtG0(var R: Record "LT CFG Grp 50127") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcGm5_TgtG0()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(-5); S.SetRange(A, 1);
        S.FilterGroup(0); S.SetRange(B, 2);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(-5);
        T.FilterGroup(0); T.SetRange(D, 4);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(0);
        L += 'before U ' + Dump_SrcGm5_TgtG0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcGm5_TgtG0(T) + ' | S ' + Dump_SrcGm5_TgtG0(S) + ' | U ' + Dump_SrcGm5_TgtG0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcGm5_TgtG0(T) + ' | U ' + Dump_SrcGm5_TgtG0(U);
    end;

    local procedure Dump_SrcGm5_TgtG0(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG0_TgtG1()
    var
        S: Record "LT CFG Grp 50128";
        T: Record "LT CFG Grp 50128";
        U: Record "LT CFG Grp 50128";
    begin
        U.DeleteAll();
        S.FilterGroup(0); S.SetRange(A, 1);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(0);
        T.FilterGroup(1); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(1);
        L += 'before U ' + Dump_SrcG0_TgtG1(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG0_TgtG1(T) + ' | S ' + Dump_SrcG0_TgtG1(S) + ' | U ' + Dump_SrcG0_TgtG1(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG0_TgtG1(T) + ' | U ' + Dump_SrcG0_TgtG1(U);
    end;

    local procedure Dump_SrcG0_TgtG1(var R: Record "LT CFG Grp 50128") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG0_TgtGm5()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(0); S.SetRange(A, 1);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(0);
        T.FilterGroup(-5); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(-5);
        L += 'before U ' + Dump_SrcG0_TgtGm5(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG0_TgtGm5(T) + ' | S ' + Dump_SrcG0_TgtGm5(S) + ' | U ' + Dump_SrcG0_TgtGm5(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG0_TgtGm5(T) + ' | U ' + Dump_SrcG0_TgtGm5(U);
    end;

    local procedure Dump_SrcG0_TgtGm5(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SrcG0_TgtG0()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(0); S.SetRange(A, 1);
        S.FilterGroup(4); S.SetRange(C, 3);
        S.FilterGroup(0);
        T.FilterGroup(0); T.SetRange(D, 4);
        T.FilterGroup(4); T.SetRange(F, 6);
        T.FilterGroup(0);
        L += 'before U ' + Dump_SrcG0_TgtG0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SrcG0_TgtG0(T) + ' | S ' + Dump_SrcG0_TgtG0(S) + ' | U ' + Dump_SrcG0_TgtG0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SrcG0_TgtG0(T) + ' | U ' + Dump_SrcG0_TgtG0(U);
    end;

    local procedure Dump_SrcG0_TgtG0(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_SameField_G2_G4_Both0()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(2); S.SetRange(A, 1);
        S.FilterGroup(0);
        T.FilterGroup(4); T.SetRange(A, 2);
        T.FilterGroup(0);
        L += 'before U ' + Dump_SameField_G2_G4_Both0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_SameField_G2_G4_Both0(T) + ' | S ' + Dump_SameField_G2_G4_Both0(S) + ' | U ' + Dump_SameField_G2_G4_Both0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_SameField_G2_G4_Both0(T) + ' | U ' + Dump_SameField_G2_G4_Both0(U);
    end;

    local procedure Dump_SameField_G2_G4_Both0(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_EmptySource_G2_TgtG4()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(2);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(4);
        L += 'before U ' + Dump_EmptySource_G2_TgtG4(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_EmptySource_G2_TgtG4(T) + ' | S ' + Dump_EmptySource_G2_TgtG4(S) + ' | U ' + Dump_EmptySource_G2_TgtG4(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_EmptySource_G2_TgtG4(T) + ' | U ' + Dump_EmptySource_G2_TgtG4(U);
    end;

    local procedure Dump_EmptySource_G2_TgtG4(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_EmptySource_G0_TgtG0()
    var
        S: Record "LT CFG Grp";
        T: Record "LT CFG Grp";
        U: Record "LT CFG Grp";
    begin
        U.DeleteAll();
        S.FilterGroup(0);
        T.FilterGroup(4); T.SetRange(D, 4);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(2); T.SetRange(F, 6);
        T.FilterGroup(0);
        L += 'before U ' + Dump_EmptySource_G0_TgtG0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_EmptySource_G0_TgtG0(T) + ' | S ' + Dump_EmptySource_G0_TgtG0(S) + ' | U ' + Dump_EmptySource_G0_TgtG0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_EmptySource_G0_TgtG0(T) + ' | U ' + Dump_EmptySource_G0_TgtG0(U);
    end;

    local procedure Dump_EmptySource_G0_TgtG0(var R: Record "LT CFG Grp") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;

    local procedure Run_EmptySource_G1_TgtG0()
    var
        S: Record "LT CFG Grp 50129";
        T: Record "LT CFG Grp 50129";
        U: Record "LT CFG Grp 50129";
    begin
        U.DeleteAll();
        S.FilterGroup(1);
        T.FilterGroup(0); T.SetRange(E, 5);
        T.FilterGroup(0);
        L += 'before U ' + Dump_EmptySource_G1_TgtG0(U);
        T.CopyFilters(S);
        L += ' | T ' + Dump_EmptySource_G1_TgtG0(T) + ' | S ' + Dump_EmptySource_G1_TgtG0(S) + ' | U ' + Dump_EmptySource_G1_TgtG0(U);
        T.SetRange(G, 7);
        L += ' | T.SetRange(G,7) T ' + Dump_EmptySource_G1_TgtG0(T) + ' | U ' + Dump_EmptySource_G1_TgtG0(U);
    end;

    local procedure Dump_EmptySource_G1_TgtG0(var R: Record "LT CFG Grp 50129") Res: Text
    var
        Groups: List of [Integer];
        Cur: Integer;
        G: Integer;
    begin
        Cur := R.FilterGroup();
        Res := 'at ' + Format(Cur);
        Groups.AddRange(-5, -1, 0, 1, 2, 4);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then
                Res += ' [' + Format(G) + ': ' + R.GetFilters() + ']';
        end;
        R.FilterGroup(Cur);
    end;
}
