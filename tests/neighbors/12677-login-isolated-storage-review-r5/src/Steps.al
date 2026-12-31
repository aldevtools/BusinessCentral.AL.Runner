/// A step of the test runner copies what the login left, before the first test (review round 2 of PR 12721, MED 1).
table 81305 "LCR Step Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Copied; Text[250]) { }
    }
}

codeunit 81305 "LCR Step"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Test Runner - Mgt", 'OnBeforeTestMethodRun', '', false, false)]
    local procedure CopiesBeforeTheFirstTest(CodeunitID: Integer; FunctionName: Text[128])
    begin
        if (CodeunitID = Codeunit::"LCR Step Copies Mode") and (FunctionName = 'Test_Step1_SameAfterEachLogin') then
            Copy('Mode');
        if (CodeunitID = Codeunit::"LCR Step Copies Count") and (FunctionName = 'Test_Step2_Count') then
            Copy('Count');
    end;

    local procedure Copy(KeyName: Text)
    var
        Row: Record "LCR Step Row";
        Api: Codeunit "LCR Api";
    begin
        Row."Entry No." := 1;
        Row.Copied := CopyStr(Api.Value(KeyName), 1, MaxStrLen(Row.Copied));
        Row.Insert();
    end;
}

// Codeunit isolation: runner 130450 runs these, BC's TestRunnerHub does not raise the event.
codeunit 81306 "LCR Step Copies Mode"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Test_Step1_SameAfterEachLogin()
    var
        Row: Record "LCR Step Row";
        Api: Codeunit "LCR Api";
    begin
        Row.Get(1);
        if (Row.Copied <> 'again') or not Api.Has('Init') then
            Error('copied %1', Row.Copied);
    end;
}

codeunit 81307 "LCR Step Copies Count"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    // Must not end with a value.
    [Test]
    procedure Test_Step2_Count()
    var
        Row: Record "LCR Step Row";
    begin
        Row.Get(1);
        Error('copied %1', Row.Copied);
    end;
}
