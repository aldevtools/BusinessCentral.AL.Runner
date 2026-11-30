// Partner app of a neighbor of the List of [Enum] login cache gate (assumption partner-login-enum-list-cache). Invented code.
// singleinstance: NP Retail's global set (cell "LT UL XA One"), kept through partner-login-enum-list-cache.
codeunit 61502 "NL Untouched"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Module"];
        Known: Boolean;
        Taken: Boolean;
        KeyLbl: Label 'NL.Key', Locked = true;

    procedure Decide()
    begin
        if not Decided then begin
            Filtered := false;
            Decided := true;
        end;
    end;

    procedure IsDecided(): Boolean
    begin
        exit(Decided);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

enum 61500 "NL Module"
{
    Extensible = false;

    value(0; None) { }
    value(1; Retail) { }
}

codeunit 61510 "NL Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Untouched: Codeunit "NL Untouched";
    begin
        Untouched.Decide();
    end;
}

// Reads the cache on the inserts of the Test Runner's rows of unit 61531 only ("Test Method Line" 130450, field 4
// "Test Codeunit"), so unit 61532 shows that the other units still run.
codeunit 61511 "NL Rows Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    var
        Untouched: Codeunit "NL Untouched";
    begin
        if RecRef.Number <> 130450 then
            exit;
        if Format(RecRef.Field(4).Value) <> '61531' then
            exit;
        if Untouched.IsDecided() then
            exit;
    end;
}
