// Links under a missing row. One rule for every measured type: a part that reads a row compares its value, a part that reads
// a missing dataitem below the first compares the type default, and nothing matches the missing first one (corpus PR 3045,
// "LT OL Link Tests", "LT SK Tests"). Not measured, so main's answer, or a refusal where main refuses the joins: parts of two
// types, two skipped missing dataitems, a DateTime under a right outer join. Each test reports its rows as its error text.

table 52230 "NL Parent"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; KI; Integer) { }
        field(3; KC; Code[10]) { }
        field(4; KD; DateTime) { }
        field(5; TX; Text[10]) { }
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
        field(7; KC2; Code[10]) { }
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

query 52237 "NL Skip Two Types"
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

query 52243 "NL Filtered Full DateTime"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = D = Child.D; SqlJoinType = FullOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = Id = Third.Id; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

query 52244 "NL Skip Text"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = T = Parent.TX; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52245 "NL Skip Two Part Code"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = KC = Parent.KC, KC2 = Child.K; SqlJoinType = InnerJoin;
            column(Tid; Id) { } } } } }
}

query 52246 "NL Skip Two Levels"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = Id = Child.Id; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

query 52247 "NL Right DateTime"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = D = Child.D; SqlJoinType = RightOuterJoin;
            column(Tid; Id) { } } } } }
}

query 52248 "NL Full Then Two Types"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        column(Cid; Id) { } dataitem(Third; "NL Third") {
            DataItemLink = KC = Child.K, BI = Child.Id; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } } } } }
}

// A link past the missing child and past a child with or without a row. Parent A has no child.
query 52249 "NL Past Present"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = KC = Parent.KC; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

query 52250 "NL Past Missing"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = BI = Parent.KI; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

query 52251 "NL Past Present Via Child"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = KC = Child.K; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

query 52252 "NL Past Missing Via Child"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Tid), ascending(Uid);
    elements { dataitem(Parent; "NL Parent") { column(P; No) { } dataitem(Child; "NL Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; F) { ColumnFilter = Fx = const(''); } column(Cid; Id) { }
        dataitem(Third; "NL Third") {
            DataItemLink = KC = Child.K, KC2 = Parent.KC; SqlJoinType = LeftOuterJoin;
            column(Tid; Id) { } dataitem(Fourth; "NL Third") {
                DataItemLink = KI = Parent.KI; SqlJoinType = LeftOuterJoin;
                column(Uid; Id) { } } } } } }
}

codeunit 52242 "NL Link Tests"
{
    Subtype = Test;

    // Parent A has no child; B has a child that passes the blank filter; D has one that does not; one child is an orphan.
    // Third row 10 holds the type defaults, row 11 the values of parent A, row 12 its Text in another case.
    local procedure Seed()
    begin
        AddParent('A', 1, 'K', 'a');
        AddParent('B', 2, 'L', 'b');
        AddParent('D', 3, 'M', 'm');
        AddChild(1, 'B', '', 'a');
        AddChild(2, 'D', 'X', 'b');
        AddChild(3, 'GONE', 'X', 'c');
        AddThird(10, 0, '', '', 0);
        AddThird(11, 1, 'K', 'a ', 0);
        AddThird(12, 0, '', 'A', 0);
    end;

    local procedure AddParent(No: Code[20]; KI: Integer; KC: Code[10]; TX: Text[10])
    var
        Parent: Record "NL Parent";
    begin
        Parent.No := No;
        Parent.KI := KI;
        Parent.KC := KC;
        Parent.TX := TX;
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
    procedure FilteredParent_DateTimeLink()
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
    procedure SkippedParent_TextLink_BlankAndCase()
    var
        Q: Query "NL Skip Text";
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
    procedure SkippedParent_DateTimeLink()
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
    procedure TwoTypes_MainAnswer()
    var
        Q: Query "NL Skip Two Types";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure TwoSkippedLevels_MainAnswer()
    var
        Q: Query "NL Skip Two Levels";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
        Error(R);
    end;

    [Test]
    procedure RightJoin_DateTimeLink_MainAnswer()
    var
        Q: Query "NL Right DateTime";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;

    [Test]
    procedure SkipPastPresentChild()
    var
        Q: Query "NL Past Present";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
        Error(R);
    end;

    [Test]
    procedure SkipPastMissingChild_MainAnswer()
    var
        Q: Query "NL Past Missing";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
        Error(R);
    end;

    [Test]
    procedure SkipPastPresentChild_ChildLinksToFiltered()
    var
        Q: Query "NL Past Present Via Child";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
        Error(R);
    end;

    [Test]
    procedure SkipPastMissingChild_ChildLinksToFiltered_MainAnswer()
    var
        Q: Query "NL Past Missing Via Child";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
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

    // Last: main refuses the joins of the next two, which marks the tests after them.
    [Test]
    procedure FilteredParent_DateTimeFullJoin_FourthItem()
    var
        Q: Query "NL Filtered Full DateTime";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3:%4 ', Q.P, Q.Cid, Q.Tid, Q.Uid);
        Error(R);
    end;

    [Test]
    procedure UnmeasuredLink_DefaultRow_WiderJoin()
    var
        Q: Query "NL Full Then Two Types";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += StrSubstNo('%1:%2:%3 ', Q.P, Q.Cid, Q.Tid);
        Error(R);
    end;
}
