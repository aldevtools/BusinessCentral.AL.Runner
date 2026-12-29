// Links under a missing row: the type default below the first dataitem, nothing from the missing first one, the ancestor's
// value when the link skips the missing parent (corpus PR 3045, "LT OL Link Tests"). A DateTime link is not measured: main's
// answer, or a refusal where main refuses the joins. Each test reports its rows as its error text.

table 52230 "NL Parent"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; KI; Integer) { }
        field(3; KC; Code[10]) { }
        field(4; KD; DateTime) { }
    }
    keys { key(PK; No) { Clustered = true; } }
}

table 52231 "NL Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentNo; Code[20]) { }
        field(3; F; Code[10]) { }
        field(4; K; Code[10]) { }
        field(5; T; Text[10]) { }
        field(6; D; DateTime) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52232 "NL Third"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; KI; Integer) { }
        field(3; KC; Code[10]) { }
        field(4; T; Text[10]) { }
        field(5; BI; Integer) { }
        field(6; D; DateTime) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 52233 "NL Filtered Then Code"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = KC = Child.K; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52234 "NL Filtered Then Text Inner"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = T = Child.T; SqlJoinType = InnerJoin;
            column(Tid; Id) { } } } } }
}

query 52235 "NL Filtered Then DateTime"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = D = Child.D; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52236 "NL Skip Integer"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52237 "NL Skip Two Part Code"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = KC = Parent.KC, BI = Child.Id; SqlJoinType = InnerJoin;
            column(Tid; Id) { } } } } }
}

query 52238 "NL Skip DateTime"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = D = Parent.KD; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52239 "NL Right Then First Item"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = KC = Parent.KC; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52240 "NL Text Full"
{
    OrderBy = ascending(Cid), ascending(Tid);
    elements { dataitem(Child; "NL Child") { column(Cid; Id) { } dataitem(Third; "NL Third") {
        DataItemLink = T = Child.T; SqlJoinType = FullOuterJoin;
        column(Tid; Id) { } } } }
}

query 52241 "NL Full Then DateTime"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = D = Child.D; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

codeunit 52242 "NL Link Tests"
{
    Subtype = Test;

    // Parent A has no child; B has a child that passes the blank filter; D has one that does not; one child is an orphan.
    // Third row 10 holds the type defaults, row 11 the values of parent A.
    local procedure Seed()
    begin
        AddParent('A', 1, 'K');
        AddParent('B', 2, 'L');
        AddParent('D', 3, 'M');
        AddChild(1, 'B', '', 'a');
        AddChild(2, 'D', 'X', 'b');
        AddChild(3, 'GONE', 'X', 'c');
        AddThird(10, 0, '', '', 0);
        AddThird(11, 1, 'K', 'a ', 0);
    end;

    local procedure AddParent(No: Code[20]; KI: Integer; KC: Code[10])
    var
        Parent: Record "NL Parent";
    begin
        Parent.No := No;
        Parent.KI := KI;
        Parent.KC := KC;
        Parent.Insert();
    end;

    local procedure AddChild(Id: Integer; ParentNo: Code[20]; F: Code[10]; T: Text[10])
    var
        Child: Record "NL Child";
    begin
        Child.Id := Id;
        Child.ParentNo := ParentNo;
        Child.F := F;
        Child.K := T;
        Child.T := T;
        Child.Insert();
    end;

    local procedure AddThird(Id: Integer; KI: Integer; KC: Code[10]; T: Text[10]; BI: Integer)
    var
        Third: Record "NL Third";
    begin
        Third.Id := Id;
        Third.KI := KI;
        Third.KC := KC;
        Third.T := T;
        Third.BI := BI;
        Third.Insert();
    end;

    [Test]
    procedure FilteredParent_CodeLink()
    var
        Q: Query "NL Filtered Then Code";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure FilteredParent_TextLink_Inner()
    var
        Q: Query "NL Filtered Then Text Inner";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure FilteredParent_DateTimeLink_StaysInner()
    var
        Q: Query "NL Filtered Then DateTime";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure SkippedParent_IntegerLink()
    var
        Q: Query "NL Skip Integer";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure SkippedParent_TwoPartCodeLink()
    var
        Q: Query "NL Skip Two Part Code";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure SkippedParent_DateTimeLink_MainAnswer()
    var
        Q: Query "NL Skip DateTime";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure MissingFirstItem_MatchesNothing()
    var
        Q: Query "NL Right Then First Item";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure TrailingBlank_FullJoin()
    var
        Q: Query "NL Text Full";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2 ', Q.Cid, Q.Tid);
        Error(R);
    end;

    // Last: the refusal of the head marks the tests after it.
    [Test]
    procedure UnmeasuredLink_DefaultRow_WiderJoin()
    var
        Q: Query "NL Full Then DateTime";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;
}
