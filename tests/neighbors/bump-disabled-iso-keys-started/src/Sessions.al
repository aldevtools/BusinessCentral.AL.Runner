// What the started sessions of this app run. Every key is Module scope, set once, and absent before.

/// The company-open subscriber that sets the key, and whether it commits. One row, written by the codeunit that starts.
table 50300 "SK Arm"
{
    DataPerCompany = false;

    fields
    {
        field(1; Place; Code[20]) { }
        field(2; Commits; Boolean) { }
        field(3; KeyName; Text[50]) { }
    }

    keys
    {
        key(PK; Place) { Clustered = true; }
    }
}

codeunit 50301 "SK Run Commits"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_RUN_C', 'a');
        Commit();
    end;
}

codeunit 50302 "SK Run Plain"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_RUN_P', 'a');
    end;
}

codeunit 50303 "SK Other Commits"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_OTHER_C', 'a');
        Commit();
    end;
}

codeunit 50304 "SK Other Plain"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_OTHER_P', 'a');
    end;
}

codeunit 50305 "SK Fail Commits"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_FAIL_C', 'a');
        Commit();
        Error('stop');
    end;
}

codeunit 50306 "SK Fail Plain"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SK_FAIL_P', 'a');
        Error('stop');
    end;
}

codeunit 50307 "SK Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50308 "SK Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure AtCompanyOpen()
    begin
        SetAt('OPEN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AtLogin()
    begin
        SetAt('LOGIN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure AtCompleted()
    begin
        SetAt('COMPLETED');
    end;

    local procedure SetAt(Place: Code[20])
    var
        Arm: Record "SK Arm";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if not Arm.Get(Place) then
            exit;
        IsolatedStorage.Set(Arm.KeyName, 'a');
        if Arm.Commits then
            Commit();
    end;
}

codeunit 50309 "SK Tools"
{
    procedure Arm(Place: Code[20]; Commits: Boolean; KeyName: Text[50])
    var
        Row: Record "SK Arm";
    begin
        Row.DeleteAll();
        Row.Place := Place;
        Row.Commits := Commits;
        Row.KeyName := KeyName;
        Row.Insert();
        Commit();
    end;

    procedure Started(Id: Integer)
    begin
        if Id = 0 then
            Error('no session started');
    end;

    procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        Company.FindFirst();
        exit(Company.Name);
    end;

    /// On BC the session can still run when the next codeunit begins, so the reader waits for the key, 30 seconds at most.
    procedure IsThere(KeyName: Text)
    var
        Value: Text;
        Tries: Integer;
    begin
        while not IsolatedStorage.Contains(KeyName) and (Tries < 150) do begin
            Sleep(200);
            Tries += 1;
        end;
        if not IsolatedStorage.Get(KeyName, Value) then
            Error('%1 is not there', KeyName);
        if Value <> 'a' then
            Error('%1 holds %2', KeyName, Value);
    end;
}
