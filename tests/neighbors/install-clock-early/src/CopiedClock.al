// Table "ICD Own" of the dependency app is written by one install routine, which fills At with CurrentDateTime.
table 50330 "IC At Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Latest; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = max("ICD Own".At);
        }
    }
    keys { key(PK; Id) { } }
}

query 50341 "IC At"
{
    elements
    {
        dataitem(Own; "ICD Own")
        {
            column(At; At) { }
        }
    }
}

codeunit 50331 "IC Copied Clock Tests"
{
    Subtype = Test;

    // Each of these reads the stored value through a copy. It is older than the login, as in BC (corpus PR 2395);
    // on main it was not. Every route of a system time field carries the mark; a field install code filled does not.
    [Test]
    procedure RowTheTestModified_CreatedAtIsBeforeLogin()
    var
        Own: Record "ICD Own";
    begin
        Own.Get(1);
        Own.Day := Today() - 1;
        Own.Modify();
        if Own.SystemCreatedAt >= LoggedIn() then
            Error('created %1, login %2', Own.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure TemporaryCopy_CreatedAtIsBeforeLogin()
    var
        Own: Record "ICD Own";
        TempOwn: Record "ICD Own" temporary;
    begin
        Own.Get(1);
        TempOwn := Own;
        TempOwn.Insert(false, true);
        TempOwn.Get(1);
        if TempOwn.SystemCreatedAt >= LoggedIn() then
            Error('created %1, login %2', TempOwn.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure FilterBeforeLogin_FindsInstallRows()
    var
        Row: Record "IC Checked";
    begin
        Row.SetFilter(SystemCreatedAt, '<%1', LoggedIn());
        if Row.IsEmpty() then
            Error('no rows');
    end;

    [Test]
    procedure QueryMaxOfCreatedAt_IsBeforeLogin()
    var
        MaxQuery: Query "IC Max Created";
    begin
        MaxQuery.Open();
        MaxQuery.Read();
        if MaxQuery.MaxCreated >= LoggedIn() then
            Error('max %1, login %2', MaxQuery.MaxCreated, LoggedIn());
    end;

    [Test]
    procedure FlowFieldMaxOfCreatedAt_IsBeforeLogin()
    var
        Host: Record "IC Flow Host";
    begin
        Host.Insert();
        Host.CalcFields(MaxCreated);
        if Host.MaxCreated >= LoggedIn() then
            Error('max %1, login %2', Host.MaxCreated, LoggedIn());
    end;

    [Test]
    procedure TimeCopyOfTheInstallClock_IsBeforeLogin()
    var
        Own: Record "ICD Own";
    begin
        Own.Get(1);
        if Own.At >= LoggedIn() then
            Error('at %1, login %2', Own.At, LoggedIn());
    end;

    local procedure LoggedIn(): DateTime
    var
        ActiveSession: Record "Active Session";
    begin
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        exit(ActiveSession."Login Datetime");
    end;

    [Test]
    procedure OneRoutineTable_ModifiedAt()
    var
        Own: Record "ICD Own";
    begin
        // Row 2: RowTheTestModified_CreatedAtIsBeforeLogin writes row 1.
        Own.Get(2);
        if Own.SystemModifiedAt >= CurrentDateTime() then
            Error('modified %1', Own.SystemModifiedAt);
    end;

    [Test]
    procedure FilledField_Read()
    var
        Own: Record "ICD Own";
    begin
        Own.Get(1);
        if Own.At >= CurrentDateTime() then
            Error('at %1', Own.At);
    end;

    [Test]
    procedure FilledField_Filter()
    var
        Own: Record "ICD Own";
    begin
        Own.SetFilter(At, '<%1', CurrentDateTime());
        if Own.Count() <> 2 then
            Error('%1 rows', Own.Count());
    end;

    [Test]
    procedure FilledField_Sort()
    var
        Own: Record "ICD Own";
    begin
        Own.SetCurrentKey(At);
        Own.FindFirst();
    end;

    [Test]
    procedure FilledField_Query()
    var
        At: Query "IC At";
    begin
        At.Open();
        At.Read();
        if At.At >= CurrentDateTime() then
            Error('at %1', At.At);
    end;

    [Test]
    procedure FilledField_FlowField()
    var
        Host: Record "IC At Host";
    begin
        Host.Insert();
        Host.CalcFields(Latest);
        if Host.Latest >= CurrentDateTime() then
            Error('latest %1', Host.Latest);
    end;
}
