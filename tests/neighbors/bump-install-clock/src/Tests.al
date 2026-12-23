// The neighbors whose answer main already gives, apart so that no refused test of main runs before them.
codeunit 50329 "IC Clean Tests"
{
    Subtype = Test;

    [Test]
    procedure DayWrittenByInstallCode_IsToday()
    var
        Row: Record "IC Checked";
    begin
        Row.Get(1);
        if (Row.Day <> Today()) or (Row.Work <> Today()) then
            Error('day %1, work date %2, today %3', Row.Day, Row.Work, Today());
    end;

    [Test]
    procedure LoginOfTheTest_IsNotAfterItsClock()
    begin
        if LoggedIn() > CurrentDateTime() then
            Error('login %1, now %2', LoggedIn(), CurrentDateTime());
        if DT2Date(LoggedIn()) <> Today() then
            Error('login %1, today %2', LoggedIn(), Today());
    end;

    [Test]
    procedure RowOfTheTest_NotOlderThanLogin()
    var
        Row: Record "IC Checked";
    begin
        Row.FindFirst();
        Row.Id := 9;
        Row.Insert();
        if Row.SystemCreatedAt < LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    // A table only the dependency's one install routine writes: a sort on the stamp is not an assumption.
    [Test]
    procedure OneRoutineTable_SortOnCreatedAt()
    var
        Row: Record "ICD Own";
    begin
        Row.SetCurrentKey(SystemCreatedAt);
        Row.FindFirst();
        if Row.Id <> 1 then
            Error('first row %1', Row.Id);
    end;

    local procedure LoggedIn(): DateTime
    var
        ActiveSession: Record "Active Session";
    begin
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        exit(ActiveSession."Login Datetime");
    end;
}

codeunit 50330 "IC Clock Tests"
{
    Subtype = Test;

    [Test]
    procedure Checked_FollowsRunOrder()
    var
        First: Record "IC Checked";
        Second: Record "IC Checked";
        Other: Record "IC Second Table";
    begin
        First.Get(1);
        Second.Get(2);
        Other.Get(1);
        if First.SystemCreatedAt >= Second.SystemCreatedAt then
            Error('first %1, second %2', First.SystemCreatedAt, Second.SystemCreatedAt);
        if Second.SystemCreatedAt > Other.SystemCreatedAt then
            Error('second %1, other table %2', Second.SystemCreatedAt, Other.SystemCreatedAt);
    end;

    [Test]
    procedure Checked_ThroughRecordRef()
    var
        Ref: RecordRef;
        Created: DateTime;
    begin
        Ref.Open(Database::"IC Checked");
        Ref.FindFirst();
        Created := Ref.Field(Ref.SystemCreatedAtNo()).Value();
        if Created >= LoggedIn() then
            Error('row %1, login %2', Created, LoggedIn());
    end;

    [Test]
    procedure Checked_FilterOnCreatedAt()
    var
        Row: Record "IC Checked";
    begin
        Row.SetFilter(SystemCreatedAt, '<%1', LoggedIn());
        if Row.Count() <> 2 then
            Error('%1 rows', Row.Count());
    end;

    [Test]
    procedure Checked_OlderThanLogin()
    var
        Row: Record "IC Checked";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure Checked_ModifiedAt()
    var
        Row: Record "IC Checked";
    begin
        Row.FindFirst();
        if Row.SystemModifiedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemModifiedAt, LoggedIn());
    end;

    [Test]
    procedure Checked_RowVersion()
    var
        Row: Record "IC Checked";
    begin
        Row.FindFirst();
        if Row.SystemRowVersion = 0 then
            Error('no version');
    end;

    [Test]
    procedure PlainInsert_CreatedAt()
    var
        Row: Record "IC Plain";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure InsertWithArguments_CreatedAt()
    var
        Row: Record "IC Insert Args";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure InsertThroughRecordRef_CreatedAt()
    var
        Row: Record "IC Through Ref";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure TwoSubscribersOfOneCodeunit_First_CreatedAt()
    var
        Row: Record "IC Pair One";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure TwoSubscribersOfOneCodeunit_Second_CreatedAt()
    var
        Row: Record "IC Pair Two";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure PlainInsertInTheOtherPart_CreatedAt()
    var
        Row: Record "IC Other Part";
    begin
        Row.FindFirst();
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure WrittenAtCompanyOpen_CreatedAt()
    var
        Row: Record "IC Open Written";
    begin
        Row.Get(1);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure DependencyPlainInsertInSharedTable_CreatedAt()
    var
        Row: Record "ICD Shared";
    begin
        Row.Get(100);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure CheckedInsertInDependencyTable_CreatedAt()
    var
        Row: Record "ICD Shared";
    begin
        Row.Get(1);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure OneRoutineTable_OlderThanLogin()
    var
        Row: Record "ICD Own";
    begin
        Row.Get(1);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure PlainInsertOfAnEventSubscriber_CreatedAt()
    var
        Row: Record "IC Subscriber Rows";
    begin
        Row.Get(3);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure CompanyOpenRecordRefTable_CreatedAt()
    var
        Row: Record "IC Open Ref";
    begin
        Row.Get(1);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure CompanyOpenRecordRefRow_CreatedAt()
    var
        Row: Record "IC Open Ref";
    begin
        Row.Get(3);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure CompanyOpenCopyRowsTable_CreatedAt()
    var
        Row: Record "IC Open Copy";
    begin
        Row.Get(11);
        if Row.SystemCreatedAt >= LoggedIn() then
            Error('row %1, login %2', Row.SystemCreatedAt, LoggedIn());
    end;

    [Test]
    procedure QueryMaxOfCreatedAt()
    var
        MaxQuery: Query "IC Max Created";
    begin
        MaxQuery.Open();
        MaxQuery.Read();
        if MaxQuery.MaxCreated >= LoggedIn() then
            Error('max %1, login %2', MaxQuery.MaxCreated, LoggedIn());
    end;

    [Test]
    procedure FlowFieldMaxOfCreatedAt()
    var
        Host: Record "IC Flow Host";
    begin
        Host.Insert();
        Host.CalcFields(MaxCreated);
        if Host.MaxCreated >= LoggedIn() then
            Error('max %1, login %2', Host.MaxCreated, LoggedIn());
    end;

    local procedure LoggedIn(): DateTime
    var
        ActiveSession: Record "Active Session";
    begin
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        exit(ActiveSession."Login Datetime");
    end;
}
