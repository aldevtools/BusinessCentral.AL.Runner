// Routes to the same rules, and the shapes that keep main's answer. Each test reports its rows as its error text, so the
// comparison of main and head shows the rows.

table 52201 "NB Parent"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; HasChild; Boolean) { }
    }
    keys { key(PK; No) { Clustered = true; } }
}

table 52202 "NB Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentNo; Code[20]) { }
        field(3; C; Code[10]) { }
        field(4; Amount; Decimal) { }
        field(5; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB Child" where(ParentNo = field(ParentNo)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52203 "NB Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 52204 "NB Blank"
{
    OrderBy = ascending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cv; C) { ColumnFilter = Cv = const(''); } column(Cid; Id) { } } } }
}

query 52205 "NB Top"
{
    OrderBy = ascending(P);
    TopNumberOfRows = 2;
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52206 "NB Order By Filtered"
{
    OrderBy = descending(Cv), descending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cv; C) { ColumnFilter = Cv = filter(<> 'X'); } column(Cid; Id) { } } } }
}

query 52207 "NB Count"
{
    OrderBy = ascending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(N) { Method = Count; } } } }
}

query 52208 "NB Count Group"
{
    OrderBy = ascending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Cv; C) { ColumnFilter = Cv = const('X'); } column(N) { Method = Count; } } } }
}

query 52209 "NB Decimal"
{
    OrderBy = ascending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; Amount) { ColumnFilter = Fx = const(0); } column(Cid; Id) { } } } }
}

query 52210 "NB FlowField"
{
    OrderBy = ascending(P);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; Cnt) { ColumnFilter = Fx = filter(0 | 1); } column(Cid; Id) { } } } }
}

query 52211 "NB Right Parent"
{
    OrderBy = ascending(Cid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin;
        column(Cid; Id) { } } } }
}

query 52212 "NB Right Parent Integer"
{
    OrderBy = ascending(Cid);
    elements { dataitem(Parent; "NB Parent") { column(H; HasChild) { ColumnFilter = H = const(false); } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin;
        column(Cid; Id) { } } } }
}

query 52213 "NB Right Deep"
{
    OrderBy = ascending(P), ascending(Cid), ascending(Gid);
    elements { dataitem(Parent; "NB Parent") { column(P; No) { } dataitem(Child; "NB Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } dataitem(Grand; "NB Child") {
            DataItemLink = Id = Child.Id; SqlJoinType = RightOuterJoin; column(Gid; Id) { } } } } }
}

codeunit 52214 "NB Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        Parent: Record "NB Parent";
        Child: Record "NB Child";
    begin
        Parent.DeleteAll();
        Child.DeleteAll();
        AddParent('D', true);
        AddParent('M', false);
        AddParent('V', true);
        AddChild(1, 'D', '', 0);
        AddChild(2, 'V', 'X', 5);
        AddChild(3, '', '', 0);
    end;

    local procedure AddParent(No: Code[20]; HasChild: Boolean)
    var
        Parent: Record "NB Parent";
    begin
        Parent.No := No;
        Parent.HasChild := HasChild;
        Parent.Insert();
    end;

    local procedure AddChild(Id: Integer; ParentNo: Code[20]; C: Code[10]; Amount: Decimal)
    var
        Child: Record "NB Child";
    begin
        Child.Id := Id;
        Child.ParentNo := ParentNo;
        Child.C := C;
        Child.Amount := Amount;
        Child.Insert();
    end;

    local procedure ReadBlank(var Q: Query "NB Blank") Rows: Text
    begin
        while Q.Read() do
            Rows += Q.P + ':' + Format(Q.Cid) + ' ';
    end;

    local procedure Say(Rows: Text)
    begin
        Error('rows <%1>', Rows);
    end;

    [Test]
    procedure Reopen_AfterClose()
    var
        Q: Query "NB Blank";
        R: Text;
    begin
        Seed();
        Q.Open();
        R := ReadBlank(Q);
        Q.Close();
        Q.Open();
        R += '| ' + ReadBlank(Q);
        Q.Close();
        Q.SetFilter(Cv, 'X');
        Q.Open();
        R += '| ' + ReadBlank(Q);
        Q.Close();
        Q.SetRange(Cv);
        Q.Open();
        R += '| ' + ReadBlank(Q);
        Say(R);
    end;

    [Test]
    procedure RunTime_SetRangeBlank()
    var
        Q: Query "NB Blank";
    begin
        Seed();
        Q.SetRange(Cv, '');
        Q.Open();
        Say(ReadBlank(Q));
    end;

    [Test]
    procedure TopNumberOfRows()
    var
        Q: Query "NB Top";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;

    [Test]
    procedure OrderBy_FilteredColumn()
    var
        Q: Query "NB Order By Filtered";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;

    [Test]
    procedure Aggregate_Count()
    var
        Q: Query "NB Count";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.N) + ' ';
        Say(R);
    end;

    [Test]
    procedure Aggregate_Count_GroupFilterRejectsBlank()
    var
        Q: Query "NB Count Group";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.N) + ' ';
        Say(R);
    end;

    [Test]
    procedure SaveAsCsv_And_Xml()
    var
        Blob: Record "NB Blob";
        OutS: OutStream;
        InS: InStream;
        Line: Text;
        R: Text;
    begin
        Seed();
        Blob.Data.CreateOutStream(OutS);
        Query.SaveAsCsv(Query::"NB Blank", OutS);
        Blob.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            R += Line + ';';
        end;
        Clear(Blob);
        Blob.Data.CreateOutStream(OutS);
        Query.SaveAsXml(Query::"NB Blank", OutS);
        Blob.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            R += Line;
        end;
        Say(R);
    end;

    [Test]
    procedure LeftChildFilter_DecimalZero()
    var
        Q: Query "NB Decimal";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;

    [Test]
    procedure RightRootFilter_RunTime()
    var
        Q: Query "NB Right Parent";
        R: Text;
    begin
        Seed();
        Q.SetRange(P, '');
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;

    [Test]
    procedure RightRootFilter_Boolean()
    var
        Q: Query "NB Right Parent Integer";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Format(Q.H) + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;

    [Test]
    procedure MainKept_RightJoinBelowFirstLevel()
    var
        Q: Query "NB Right Deep";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ':' + Format(Q.Gid) + ' ';
        Say(R);
    end;

    // Last: it is refused on main and head, and a refusal marks the tests after it.
    [Test]
    procedure MainKept_FlowFieldFilter()
    var
        Q: Query "NB FlowField";
        R: Text;
    begin
        Seed();
        Q.Open();
        while Q.Read() do
            R += Q.P + ':' + Format(Q.Cid) + ' ';
        Say(R);
    end;
}
