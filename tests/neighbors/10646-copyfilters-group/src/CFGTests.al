// Neighbors of CopyFilters moving the filter group (runner issue 10646). Each test states the group the target stands in.
// TemporaryBoth moves the group like the other kinds (corpus PR 2583); SelfCopy copies nothing.
table 97970 "CFG Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 97971 "CFG Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "CFG Row";
        Id: Integer;
    begin
        Row.DeleteAll();
        for Id := 1 to 4 do begin
            Row.Id := Id;
            Row.Tag := Id mod 2;
            Row.Insert();
        end;
    end;

    [Test]
    procedure SourceGroup1_TargetGroup0()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(1);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '1' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure SourceGroup2_TargetGroup0()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(2);
        R.SetRange(Tag, 1);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '2' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure SourceGroup0_TargetGroup2()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        C.FilterGroup(2);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '0' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure SourceGroup2_Count()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(2);
        R.SetRange(Tag, 1);
        C.CopyFilters(R);
        if C.Count() <> 2 then
            Error('count %1', C.Count());
        if Format(C.FilterGroup()) <> '2' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure SourceGroupMinus1()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(-1);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '-1' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure SourceGroup10()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(10);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '10' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure TargetGroup1_SourceGroup0()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        C.FilterGroup(1);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '0' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure TargetGroup1_SourceGroup2()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(2);
        C.FilterGroup(1);
        C.CopyFilters(R);
        if Format(C.FilterGroup()) <> '2' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure TemporarySource()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        T.FilterGroup(2);
        C.CopyFilters(T);
        if Format(C.FilterGroup()) <> '2' then
            Error('filter group %1', C.FilterGroup());
    end;

    [Test]
    procedure TemporaryTarget()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        R.FilterGroup(2);
        T.CopyFilters(R);
        if Format(T.FilterGroup()) <> '2' then
            Error('filter group %1', T.FilterGroup());
    end;

    [Test]
    procedure TemporaryBoth()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        T.FilterGroup(2);
        U.CopyFilters(T);
        if Format(U.FilterGroup()) <> '2' then
            Error('filter group %1', U.FilterGroup());
    end;

    [Test]
    procedure SelfCopy()
    var
        R: Record "CFG Row";
        C: Record "CFG Row";
        T: Record "CFG Row" temporary;
        U: Record "CFG Row" temporary;
    begin
        Seed();
        C.FilterGroup(2);
        C.CopyFilters(C);
        if Format(C.FilterGroup()) <> '2' then
            Error('filter group %1', C.FilterGroup());
    end;
}

table 97972 "CFG Taken Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// The holder takes its set back after CopyFilters copied it: no cell reads the copy, and main refused the CopyFilters.
codeunit 97973 "CFG Take Back Tests"
{
    Subtype = Test;

    [Test]
    procedure HolderTakesBackAfterCopyFilters()
    var
        R: Record "CFG Taken Row";
        C: Record "CFG Taken Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Tag, 1);
        C.CopyFilters(R);
        R.SetRange(Tag);
        if C.Count() <> 0 then
            Error('rows %1', C.Count());
    end;
}
