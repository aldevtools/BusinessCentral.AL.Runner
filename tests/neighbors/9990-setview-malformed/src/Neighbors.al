// Neighbors of the shapes corpus PR 1838 (record/views/SetViewMalformed.al) measures for Record.SetView. Each test changes one
// fact of a measured cell: the caller (RecordRef), the record (temporary), a used TryFunction, the condition count, the keyword,
// the case of a prefix, two fields with the prefix, the type of FILTER(), and the parts around an empty WHERE.

table 91562 "NSV Job"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; "Customer Name"; Text[50]) { }
        field(4; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 91563 "NSV One"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 91564 "NSV Tests"
{
    Subtype = Test;

    local procedure Seed(var Job: Record "NSV One")
    begin
        Job.DeleteAll();
        Add('A', 'C1');
        Add('B', 'C2');
        Add('C', 'C1');
        Job.SetRange("Customer No.", 'C2');
    end;

    local procedure Add(Code: Code[20]; CustomerNo: Code[20])
    var
        Job: Record "NSV One";
    begin
        Job.Code := Code;
        Job."Customer No." := CustomerNo;
        Job.Insert();
    end;

    [TryFunction]
    local procedure TrySetView(var Job: Record "NSV One"; View: Text)
    begin
        Job.SetView(View);
    end;

    // Neighbor: the prefix in lower case, not measured: main's reading (main drops the condition).
    [Test]
    procedure PrefixLowerCase()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        Job.SetView('WHERE(customer=FILTER(C1))');
        if Job.GetFilter("Customer No.") <> '' then
            Error('filter %1', Job.GetFilter("Customer No."));
    end;

    // Neighbor: two field names start with the prefix, not measured: main's reading (main drops the condition).
    [Test]
    procedure PrefixOfTwoFields()
    var
        Job: Record "NSV Job";
    begin
        Job.SetView('WHERE(Customer=FILTER(C1))');
        if Job.GetFilters() <> '' then
            Error('filters %1', Job.GetFilters());
    end;

    // Served: the measured prefix of one field name.
    [Test]
    procedure PrefixOfOneField()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        Job.SetView('WHERE(Customer=FILTER(C1))');
        if Job.Count() <> 2 then
            Error('count %1', Job.Count());
    end;

    // Neighbor: FILTER() on an Integer field, pinned before this change: main's reading.
    [Test]
    procedure EmptyFilterOnInteger()
    var
        Job: Record "NSV Job";
    begin
        Job.SetView('WHERE(Amount=FILTER())');
        if Job.GetFilter(Amount) <> '==' then
            Error('filter %1', Job.GetFilter(Amount));
    end;

    // Neighbor: a name with an unbalanced parenthesis and CONST, not measured: main's reading.
    [Test]
    procedure UnbalancedNameConst()
    var
        Job: Record "NSV One";
    begin
        asserterror Job.SetView('WHERE(NoSuch(o=CONST(X))');
    end;

    // Neighbor: the only condition on a name of no field, pinned before this change: main's reading.
    [Test]
    procedure UnknownAlone()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        Job.SetView('WHERE(NoSuchField=FILTER(X))');
        if Job.Count() <> 3 then
            Error('count %1', Job.Count());
    end;
}

// Main refuses each of these; head keeps that. A codeunit of its own, so the refusals do not mark the other tests.
codeunit 91565 "NSV Refused"
{
    Subtype = Test;

    local procedure Seed(var Job: Record "NSV One")
    begin
        Job.DeleteAll();
        Add('A', 'C1');
        Add('B', 'C2');
        Add('C', 'C1');
        Job.SetRange("Customer No.", 'C2');
    end;

    local procedure Add(Code: Code[20]; CustomerNo: Code[20])
    var
        Job: Record "NSV One";
    begin
        Job.Code := Code;
        Job."Customer No." := CustomerNo;
        Job.Insert();
    end;

    [TryFunction]
    local procedure TrySetView(var Job: Record "NSV One"; View: Text)
    begin
        Job.SetView(View);
    end;

    // Neighbor: RecordRef.SetView, not measured: main's reading.
    [Test]
    procedure RecordRefEmptyWhere()
    var
        Job: Record "NSV One";
        Ref: RecordRef;
    begin
        Seed(Job);
        Ref.GetTable(Job);
        asserterror Ref.SetView('WHERE()');
    end;

    // Neighbor: a temporary record, not measured: main's reading.
    [Test]
    procedure TemporaryEmptyWhere()
    var
        Job: Record "NSV One" temporary;
    begin
        asserterror Job.SetView('WHERE()');
    end;

    // Neighbor: a used TryFunction around a raising shape, not measured: main's reading.
    [Test]
    procedure UsedTryEmptyWhere()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        if TrySetView(Job, 'WHERE()') then
            Error('no error');
    end;

    // Neighbor: ORDER before an empty WHERE, not measured: main's reading.
    [Test]
    procedure OrderThenEmptyWhere()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        asserterror Job.SetView('ORDER(Ascending) WHERE()');
    end;

    // Neighbor: SORTING of no field before an empty WHERE, not measured: main's reading.
    [Test]
    procedure UnknownSortingThenEmptyWhere()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        asserterror Job.SetView('SORTING(NoSuch) WHERE()');
    end;

    // Neighbor: three conditions, one of a name of no field, not measured: main's reading.
    [Test]
    procedure UnknownAmongThree()
    var
        Job: Record "NSV Job";
    begin
        Job.SetView('WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER(X),Amount=FILTER(1))');
        if Job.GetFilters() = '' then
            Error('no filter');
    end;

    // Neighbor: two conditions, the name of no field with CONST, not measured: main's reading.
    [Test]
    procedure UnknownConstAmongTwo()
    var
        Job: Record "NSV One";
    begin
        Job.SetView('WHERE(Customer No.=FILTER(C1),NoSuchField=CONST(X))');
        if Job.GetFilter("Customer No.") <> 'C1' then
            Error('filter %1', Job.GetFilter("Customer No."));
    end;

    // Neighbor: two conditions, both names of no field, not measured: main's reading.
    [Test]
    procedure TwoUnknown()
    var
        Job: Record "NSV One";
    begin
        Job.SetView('WHERE(NoSuchA=FILTER(X),NoSuchB=FILTER(Y))');
        if Job.GetFilters() <> '' then
            Error('filters %1', Job.GetFilters());
    end;

    // Neighbor: CONST() on a Code field, not measured: main's reading.
    [Test]
    procedure EmptyConstOnCode()
    var
        Job: Record "NSV One";
    begin
        Job.SetView('WHERE(Customer No.=CONST())');
        if Job.GetFilter("Customer No.") <> '''''' then
            Error('filter %1', Job.GetFilter("Customer No."));
    end;

    // Neighbor: FILTER() on a Code field through RecordRef, not measured: main's reading.
    [Test]
    procedure RecordRefEmptyFilterOnCode()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NSV One");
        Ref.SetView('WHERE(Customer No.=FILTER())');
        if Ref.GetFilters() <> 'Customer No.: ==' then
            Error('filters %1', Ref.GetFilters());
    end;
}

// The served raising shapes, apart, so main's refusal of them does not mark the other tests.
codeunit 91566 "NSV Raises"
{
    Subtype = Test;

    local procedure Seed(var Job: Record "NSV One")
    begin
        Job.DeleteAll();
        Add('A', 'C1');
        Add('B', 'C2');
        Add('C', 'C1');
        Job.SetRange("Customer No.", 'C2');
    end;

    local procedure Add(Code: Code[20]; CustomerNo: Code[20])
    var
        Job: Record "NSV One";
    begin
        Job.Code := Code;
        Job."Customer No." := CustomerNo;
        Job.Insert();
    end;

    [TryFunction]
    local procedure TrySetView(var Job: Record "NSV One"; View: Text)
    begin
        Job.SetView(View);
    end;

    // Served: the measured empty WHERE, called without asserterror. The test fails with BC's error.
    [Test]
    procedure EmptyWhereWithoutAsserterror()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        Job.SetView('WHERE()');
    end;

    // Served: the measured empty WHERE inside asserterror, the error text read back.
    [Test]
    procedure EmptyWhereErrorText()
    var
        Job: Record "NSV One";
    begin
        Seed(Job);
        asserterror Job.SetView('WHERE()');
        if StrPos(GetLastErrorText(), 'Invalid expression of type: table view.') <> 1 then
            Error('text %1', GetLastErrorText());
        if Job.GetFilter("Customer No.") <> 'C2' then
            Error('filter %1', Job.GetFilter("Customer No."));
    end;
}
