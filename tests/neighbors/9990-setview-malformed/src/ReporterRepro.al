// The repro of al-runner issue 9990, unchanged.

table 91560 "PSV Job"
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

codeunit 91561 "PSV Tests"
{
    Subtype = Test;

    [Test]
    procedure SetViewEmptyWhere()
    var
        Job: Record "PSV Job";
    begin
        asserterror Job.SetView('WHERE()');
        Error('MEASURED empty-where raised=%1 text=%2', GetLastErrorText() <> '', GetLastErrorText());
    end;

    [Test]
    procedure SetViewUnknownField()
    var
        Job: Record "PSV Job";
    begin
        asserterror Job.SetView('WHERE(NFILTER(o.=X1))');
        Error('MEASURED unknown-field raised=%1 text=%2', GetLastErrorText() <> '', GetLastErrorText());
    end;

    [Test]
    procedure SetViewQualifiedFieldName()
    var
        Job: Record "PSV Job";
    begin
        asserterror Job.SetView('WHERE(Some Table: Customer No.=FILTER(C1))');
        Error('MEASURED qualified-name raised=%1 text=%2', GetLastErrorText() <> '', GetLastErrorText());
    end;

    [Test]
    procedure SetViewWellFormed()
    var
        Job: Record "PSV Job";
    begin
        Job.SetView('WHERE(Customer No.=FILTER(C1))');
        Error('MEASURED well-formed filter=%1', Job.GetFilter("Customer No."));
    end;
}
