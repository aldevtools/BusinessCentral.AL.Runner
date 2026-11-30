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

// Reads the cache in the setup ask of every table, turns nothing on and leaves nothing.
codeunit 61511 "NL Rows Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Untouched: Codeunit "NL Untouched";
    begin
        if Untouched.IsDecided() then
            exit;
    end;
}
