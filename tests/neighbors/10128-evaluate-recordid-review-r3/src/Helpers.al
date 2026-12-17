// Review round 3, H9 and H10: the caller the missing-object error of RecordRef.Get of a RecordId of no table names, as a
// statement (corpus PR 1906, RecordRefGetCallerName.al). `al-runner test` runs these codeunits through Microsoft's runner
// 130450 ("Test Runner - Mgt" below the test codeunit), so the test method's caller is "Test Runner - Mgt"; al-runner's own
// runner (replayed 130450 frames, TestRunnerHub) is covered by al-testrun `record_ref_get_caller_tests.rs`.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; NB10128R3Exc) { }
    }
}

table 51340 "NB10128R3 Tab"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 51341 "NB10128R3 Lib"
{
    procedure ExpectCaller(Caller: Text)
    var
        T: Text;
    begin
        T := GetLastErrorText();
        if StrPos(T, 'from the object ' + Caller + '. An object with that ID does not exist') = 0 then
            Error('got <%1>, wanted caller <%2>', T, Caller);
    end;

    procedure ExpectErrorObject()
    var
        Ex: DotNet NB10128R3Exc;
    begin
        Ex := GetLastErrorObject();
        if Ex.GetType().FullName <> 'Microsoft.Dynamics.Nav.Types.Exceptions.NavALException' then
            Error('class <%1>', Ex.GetType().FullName);
        if Ex.Message <> GetLastErrorText() then
            Error('message <%1>', Ex.Message);
    end;

    procedure FormatErrorObject(): Text
    var
        Ex: DotNet NB10128R3Exc;
    begin
        Ex := GetLastErrorObject();
        exit(Format(Ex));
    end;

    procedure DoGet(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;

    procedure RaiseEvent(var RR: RecordRef; R: RecordId)
    begin
        OnGet(RR, R);
    end;

    [IntegrationEvent(false, false)]
    procedure OnGet(var RR: RecordRef; R: RecordId)
    begin
    end;
}

codeunit 51342 "NB10128R3 Run"
{
    var
        Rid: RecordId;
        OpenIt: Boolean;

    trigger OnRun()
    var
        RR: RecordRef;
    begin
        if OpenIt then
            RR.Open(Database::"NB10128R3 Tab");
        RR.Get(Rid);
    end;

    procedure SetUp(R: RecordId; DoOpen: Boolean)
    begin
        Rid := R;
        OpenIt := DoOpen;
    end;
}

codeunit 51343 "NB10128R3 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB10128R3 Lib", 'OnGet', '', false, false)]
    local procedure DoGetOnEvent(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;
}
