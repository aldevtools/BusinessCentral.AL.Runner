// Shapes of the rule "all joins first, then one filter pass" (the matrix cells of corpus PR 3045), the link from a
// dataitem without a row, and the shapes that keep main's answer. Each test reports its rows as its error text.

table 52220 "NB Third"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; C; Code[10]) { }
        field(3; N; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// A full outer join that is not the innermost: main refuses the shape of the joins.
query 52221 "NB Full Then Code Link"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NB Third") {
            DataItemLink = C = Child.C; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52222 "NB Full Then Integer Link"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NB Third") {
            DataItemLink = N = Child.Id; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52223 "NB Left Then Code Link"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NB Third") {
            DataItemLink = C = Child.C; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52224 "NB Left Then Integer Link"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NB Third") {
            DataItemLink = N = Child.Id; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52225 "NB Filtered Then Left"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NB Third") {
            DataItemLink = Id = Child.Id; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52227 "NB Right Root Boolean"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { }
        filter(Fb; HasChild) { ColumnFilter = Fb = const(false); }
        dataitem(Child; "NB Child") {
            DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin;
            column(Cid; Id) { } } } }
}

codeunit 52228 "NB Join Tests"
{
    Subtype = Test;

    local procedure AddParent(No: Code[20])
    var
        Parent: Record "NB Parent";
    begin
        Parent.No := No;
        Parent.Insert();
    end;

    local procedure AddChild(Id: Integer; ParentNo: Code[20]; C: Code[10])
    var
        Child: Record "NB Child";
    begin
        Child.Id := Id;
        Child.ParentNo := ParentNo;
        Child.C := C;
        Child.Insert();
    end;

    local procedure AddThird(Id: Integer; C: Code[10]; N: Integer)
    var
        Third: Record "NB Third";
    begin
        Third.Id := Id;
        Third.C := C;
        Third.N := N;
        Third.Insert();
    end;

    // Parent A has no child; parent B has a child that passes the blank filter; parent D has one that does not.
    local procedure SeedRows()
    begin
        AddParent('A');
        AddParent('B');
        AddParent('D');
        AddChild(1, 'B', '');
        AddChild(2, 'D', 'X');
        AddChild(3, 'GONE', 'X');
    end;

    // Not measured: main's answer, the missing child links to nothing.
    [Test]
    procedure CodeLinkFromMissing_LeftJoins()
    var
        Q: Query "NB Left Then Code Link";
        R: Text;
    begin
        SeedRows();
        AddThird(1, '', 0);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure IntegerLinkFromMissing_LeftJoins()
    var
        Q: Query "NB Left Then Integer Link";
        R: Text;
    begin
        SeedRows();
        AddThird(1, '', 0);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure FilteredJoinThenLeftJoin()
    var
        Q: Query "NB Filtered Then Left";
        R: Text;
    begin
        SeedRows();
        AddThird(1, '', 0);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure RootBooleanFilter_RightJoin()
    var
        Q: Query "NB Right Root Boolean";
        R: Text;
    begin
        SeedRows();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2 ', Q.P, Q.Cid);
        Error(R);
    end;

    // From here on main refuses the shape of the joins. The refusal of the head is last: it marks the tests after it.
    [Test]
    procedure CodeLinkFromMissing_NoDefaultRow_WiderJoin()
    var
        Q: Query "NB Full Then Code Link";
        R: Text;
    begin
        SeedRows();
        AddThird(1, 'X', 1);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure IntegerLinkFromMissing_WiderJoin()
    var
        Q: Query "NB Full Then Integer Link";
        R: Text;
    begin
        SeedRows();
        AddThird(1, '', 0);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure CodeLinkFromMissing_DefaultRow_WiderJoin()
    var
        Q: Query "NB Full Then Code Link";
        R: Text;
    begin
        SeedRows();
        AddThird(1, '', 0);
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;
}
