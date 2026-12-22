// Review round 1 of the Record.SetView malformed-view change (corpus PR 1838, record/views/SetViewMalformed.al).
// "NSR Served": one test per served cell of the probe, with the cell's result, so CI checks each arm before the corpus bump.
// "NSR Keep Answers" and "NSR Keep Refused": the shapes next to the cells that the probe does not measure (value and name
// forms, an empty FILTER() value, Field<n>, keyword case, a guarded Codeunit.Run). Each keeps main's result.

table 91580 "NSR Job"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByCustomer; "Customer No.") { }
    }
}

codeunit 91581 "NSR Seed"
{
    procedure Seed(var Job: Record "NSR Job")
    begin
        Job.DeleteAll();
        Add('A', 'C1');
        Add('B', 'C2');
        Add('C', 'C1');
        Commit();
        Job.SetRange("Customer No.", 'C2');
    end;

    local procedure Add(Code: Code[20]; CustomerNo: Code[20])
    var
        Job: Record "NSR Job";
    begin
        Job.Code := Code;
        Job."Customer No." := CustomerNo;
        Job.Insert();
    end;

    // The probe's raising cells: the error text, then the record keeps its filter.
    procedure ExpectInvalid(View: Text)
    var
        Job: Record "NSR Job";
    begin
        Seed(Job);
        asserterror Job.SetView(View);
        if GetLastErrorText() <> 'Invalid expression of type: table view.\' + View then
            Error('text %1', GetLastErrorText());
        if Job.GetFilters() <> 'Customer No.: C2' then
            Error('filters %1', Job.GetFilters());
        if Job.Count() <> 1 then
            Error('count %1', Job.Count());
    end;

    // The probe's cells that set a view: the filters and the count after the call.
    procedure ExpectView(View: Text; Filters: Text; Count: Integer)
    var
        Job: Record "NSR Job";
    begin
        Seed(Job);
        Job.SetView(View);
        if Job.GetFilters() <> Filters then
            Error('filters %1', Job.GetFilters());
        if Job.Count() <> Count then
            Error('count %1', Job.Count());
    end;
}

// Served: each cell of the probe that the change serves, with the cell's result.
codeunit 91582 "NSR Served"
{
    Subtype = Test;

    var
        S: Codeunit "NSR Seed";

    // SetView_EmptyWhereWithSpace.
    [Test]
    procedure EmptyWhereWithSpace()
    begin
        S.ExpectInvalid('WHERE( )');
    end;

    // SetView_EmptyWhereWithSorting.
    [Test]
    procedure EmptyWhereWithSorting()
    begin
        S.ExpectInvalid('SORTING(Code) WHERE()');
    end;

    // SetView_EmptyWhereWithVersion.
    [Test]
    procedure EmptyWhereWithVersion()
    begin
        S.ExpectInvalid('VERSION(1) SORTING(Code) WHERE()');
    end;

    // SetView_EmptyFieldName.
    [Test]
    procedure EmptyFieldName()
    begin
        S.ExpectInvalid('WHERE(=FILTER(X))');
    end;

    // SetView_UnknownFieldOpenParen.
    [Test]
    procedure UnknownFieldOpenParen()
    begin
        S.ExpectView('WHERE(NoSuch(o=FILTER(X))', '', 3);
    end;

    // SetView_UnknownFieldCloseParen.
    [Test]
    procedure UnknownFieldCloseParen()
    begin
        S.ExpectView('WHERE(NoSuch)o=FILTER(X))', '', 3);
    end;

    // SetView_UnknownFieldAfterValid.
    [Test]
    procedure UnknownFieldAfterValid()
    begin
        S.ExpectView('WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER(X))', 'Customer No.: C1', 2);
    end;

    // SetView_UnknownFieldBeforeValid.
    [Test]
    procedure UnknownFieldBeforeValid()
    begin
        S.ExpectView('WHERE(NoSuchField=FILTER(X),Customer No.=FILTER(C1))', 'Customer No.: C1', 2);
    end;

    // SetView_MisspelledWhere.
    [Test]
    procedure MisspelledWhere()
    begin
        S.ExpectInvalid('WHERES(Customer No.=FILTER(C1))');
    end;

    // SetView_MisspelledSorting.
    [Test]
    procedure MisspelledSorting()
    begin
        S.ExpectInvalid('SORTIN(Code) WHERE(Customer No.=FILTER(C1))');
    end;

    // SetView_MisspelledFilter.
    [Test]
    procedure MisspelledFilter()
    begin
        S.ExpectInvalid('WHERE(Customer No.=FILTERS(C1))');
    end;

    // SetView_WhereWithoutParentheses.
    [Test]
    procedure WhereWithoutParentheses()
    begin
        S.ExpectInvalid('WHERE Customer No.=FILTER(C1)');
    end;

    // SetView_WhereWithoutValue.
    [Test]
    procedure WhereWithoutValue()
    begin
        S.ExpectInvalid('WHERE(Customer No.=)');
    end;

    // SetView_WhereWithoutOperator.
    [Test]
    procedure WhereWithoutOperator()
    begin
        S.ExpectInvalid('WHERE(Customer No.)');
    end;

    // SetView_ValidFieldNoKeyword.
    [Test]
    procedure ValidFieldNoKeyword()
    begin
        S.ExpectInvalid('WHERE(Customer No.=C1)');
    end;

    // SetView_UnknownFieldNoKeyword.
    [Test]
    procedure UnknownFieldNoKeyword()
    begin
        S.ExpectInvalid('WHERE(NoSuchField=X1)');
    end;

    // SetView_EmptyFilterValue: FILTER() on a Code field.
    [Test]
    procedure EmptyFilterValueOnCode()
    begin
        S.ExpectView('WHERE(Customer No.=FILTER())', 'Customer No.: ==', 3);
    end;
}

// Neighbors main answers. Each keeps main's answer.
codeunit 91583 "NSR Keep Answers"
{
    Subtype = Test;

    var
        S: Codeunit "NSR Seed";

    // Empty name with an empty FILTER() value: the cell has FILTER(X). Main clears the view.
    [Test]
    procedure EmptyNameEmptyFilter()
    begin
        S.ExpectView('WHERE(=FILTER())', '', 3);
    end;

    // The unbalanced name with a lower-case WHERE: the cell writes WHERE. Main raises.
    [Test]
    procedure UnbalancedNameLowerCaseWhere()
    var
        Job: Record "NSR Job";
    begin
        S.Seed(Job);
        asserterror Job.SetView('where(NoSuch(o=FILTER(X))');
    end;
}

// Neighbors main does not run. Each stays not run.
codeunit 91584 "NSR Keep Refused"
{
    Subtype = Test;

    var
        S: Codeunit "NSR Seed";

    // A quoted value: the cells have C1 and X1.
    [Test]
    procedure QuotedValue()
    begin
        S.ExpectInvalid('WHERE(Customer No.=''C1'')');
    end;

    // A range value.
    [Test]
    procedure RangeValue()
    begin
        S.ExpectInvalid('WHERE(Customer No.=C1..C3)');
    end;

    // A Field<n> name without a keyword: the cells name the field by its name.
    [Test]
    procedure FieldNumberNoKeyword()
    begin
        S.ExpectInvalid('WHERE(Field2=C1)');
    end;

    // The keyword CONST as the value.
    [Test]
    procedure ConstAsValue()
    begin
        S.ExpectInvalid('WHERE(Customer No.=CONST)');
    end;

    // A Field<n> name without `=`.
    [Test]
    procedure FieldNumberWithoutOperator()
    begin
        S.ExpectInvalid('WHERE(Field2)');
    end;

    // FILTERS with an empty value: the cell has FILTERS(C1).
    [Test]
    procedure EmptyFilters()
    begin
        S.ExpectInvalid('WHERE(Customer No.=FILTERS())');
    end;

    // Field99 next to a valid condition: Field99 is measured only as the only condition.
    [Test]
    procedure FieldNumberAmongTwo()
    begin
        S.ExpectView('WHERE(Customer No.=FILTER(C1),Field99=FILTER(X))', 'Customer No.: C1', 2);
    end;

    // An empty FILTER() on the unknown name next to a valid condition.
    [Test]
    procedure EmptyUnknownAmongTwo()
    begin
        S.ExpectView('WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER())', 'Customer No.: C1', 2);
    end;

    // Lower-case where(): the cells write WHERE.
    [Test]
    procedure LowerCaseEmptyWhere()
    begin
        S.ExpectInvalid('where()');
    end;

    // Lower-case where and filter without the parenthesis.
    [Test]
    procedure LowerCaseWhereWithoutParentheses()
    begin
        S.ExpectInvalid('where Customer No.=filter(C1)');
    end;

    // An empty WHERE in the OnRun of a codeunit run by a guarded Codeunit.Run: the cells raise under asserterror only.
    [Test]
    procedure GuardedRunEmptyWhere()
    var
        Job: Record "NSR Job";
    begin
        S.Seed(Job);
        if Codeunit.Run(Codeunit::"NSR Run Empty Where") then
            Error('ran');
        if StrPos(GetLastErrorText(), 'Invalid expression of type: table view.') <> 1 then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 91585 "NSR Run Empty Where"
{
    trigger OnRun()
    var
        Job: Record "NSR Job";
    begin
        Job.SetView('WHERE()');
    end;
}
