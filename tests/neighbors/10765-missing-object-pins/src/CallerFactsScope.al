// The cells of corpus tests/al-language-onprem/datatypes/codeunit/run/MissingCallerFactsScope.al, as a neighbor app, without those that main and this branch refuse.
codeunit 50830 "MCG Inner"
{
    [Scope('OnPrem')]
    procedure ScopedCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [Scope('OnPrem')]
    procedure ScopedReport()
    begin
        Report.Run(99999999);
    end;

    [Scope('OnPrem')]
    procedure ScopedTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    procedure Plain()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50831 "MCG Outer"
{
    procedure ScopedCodeunit()
    var
        Inner: Codeunit "MCG Inner";
    begin
        Inner.ScopedCodeunit();
    end;

    procedure ScopedReport()
    var
        Inner: Codeunit "MCG Inner";
    begin
        Inner.ScopedReport();
    end;

    procedure ScopedTable()
    var
        Inner: Codeunit "MCG Inner";
    begin
        Inner.ScopedTable();
    end;

    [Scope('OnPrem')]
    procedure ScopedCaller()
    var
        Inner: Codeunit "MCG Inner";
    begin
        Inner.Plain();
    end;
}

codeunit 50832 "MCG Missing Caller Scope Facts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MissingCaller_Nested_Scope_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCG Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ScopedCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCG Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Scope_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCG Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ScopedReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCG Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Scope_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCG Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ScopedTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCG Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CallerScope()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCG Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ScopedCaller();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCG Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    local procedure Initialize()
    begin
        // No table is used: nothing to clean.
    end;
}
