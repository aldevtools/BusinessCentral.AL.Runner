// The caller sets filters in group 0 and group 2 and calls the write with Rec left in group 2 (corpus PR 1938
// XRecCallShapesTests.al RunFg shape 4, measured for Modify(true) only: Flt_TabM_CallerFilterGroup2_ReadInGroup2 :2349).
// The triggers read xRec's filters and FilterGroup() in group 2, then after Rec.FilterGroup(0); the test reads the caller's.
table 52920 "RV3 CG Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV3 Log";

    local procedure Read()
    begin
        if Log.Mode() <> 'cg' then
            exit;
        Log.Add('X=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('X0=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()));
    end;

    trigger OnInsert()
    begin
        Read();
    end;

    trigger OnModify()
    begin
        Read();
    end;

    trigger OnDelete()
    begin
        Read();
    end;

    trigger OnRename()
    begin
        Read();
    end;
}

tableextension 52921 "RV3 CG Row Ext" extends "RV3 CG Row"
{
    fields
    {
        field(52921; E; Integer) { }
    }

    trigger OnBeforeModify()
    begin
    end;
}

table 52922 "RV3 CG Plain"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV3 Log";

    trigger OnModify()
    begin
        if Log.Mode() <> 'cg' then
            exit;
        Log.Add('X=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('X0=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()));
    end;
}

codeunit 52923 "RV3 CG Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV3 Log";

    local procedure Seed(var R: Record "RV3 CG Row")
    begin
        R.DeleteAll();
        Log.Reset('');
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        R.Get('A');
        R.V := 'buf';
    end;

    local procedure Group2(var R: Record "RV3 CG Row"; WithGroup0: Boolean)
    begin
        if WithGroup0 then
            R.SetRange(V, 'a');
        R.FilterGroup(2);
        R.SetRange(V, 'b');
        Log.Reset('cg');
    end;

    local procedure Check(var R: Record "RV3 CG Row"; Exp: Text)
    begin
        Log.Add('C=' + R.GetFilters() + ' CG=' + Format(R.FilterGroup()));
        if Log.Get() <> Exp then
            Error('%1', Log.Get());
    end;

    [Test]
    procedure CG_Modify_True()
    var
        R: Record "RV3 CG Row";
    begin
        Seed(R);
        Group2(R, true);
        R.Modify(true);
        Check(R, 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;');
    end;

    [Test]
    procedure CG_Modify_False()
    var
        R: Record "RV3 CG Row";
    begin
        Seed(R);
        Group2(R, true);
        R.Modify(false);
        Check(R, 'C=V: b CG=2;');
    end;

    [Test]
    procedure CG_Insert_True()
    var
        R: Record "RV3 CG Row";
    begin
        R.DeleteAll();
        R.Init();
        R.K := 'A';
        R.V := 'buf';
        Group2(R, true);
        R.Insert(true);
        Check(R, 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;');
    end;

    [Test]
    procedure CG_Delete_True()
    var
        R: Record "RV3 CG Row";
    begin
        Seed(R);
        Group2(R, true);
        R.Delete(true);
        Check(R, 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;');
    end;

    [Test]
    procedure CG_Rename()
    var
        R: Record "RV3 CG Row";
    begin
        Seed(R);
        Group2(R, true);
        R.Rename('B');
        Check(R, 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;');
    end;

    [Test]
    procedure CG_Modify_Temporary()
    var
        R: Record "RV3 CG Row" temporary;
    begin
        Seed(R);
        Group2(R, true);
        R.Modify(true);
        Check(R, 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;');
    end;

    [Test]
    procedure CG_Modify_Group2Only()
    var
        R: Record "RV3 CG Row";
    begin
        Seed(R);
        Group2(R, false);
        R.Modify(true);
        Check(R, 'X=V: b XG=2;X0= XG=0;C= CG=0;');
    end;

    [Test]
    procedure CG_Modify_NoExtensions()
    var
        P: Record "RV3 CG Plain";
    begin
        P.DeleteAll();
        Log.Reset('');
        P.Init();
        P.K := 'A';
        P.V := 'sto';
        P.Insert();
        P.Get('A');
        P.V := 'buf';
        P.SetRange(V, 'a');
        P.FilterGroup(2);
        P.SetRange(V, 'b');
        Log.Reset('cg');
        P.Modify(true);
        Log.Add('C=' + P.GetFilters() + ' CG=' + Format(P.FilterGroup()));
        if Log.Get() <> 'X=V: b XG=2;X0=V: a XG=0;C=V: a CG=0;' then
            Error('%1', Log.Get());
    end;
}
