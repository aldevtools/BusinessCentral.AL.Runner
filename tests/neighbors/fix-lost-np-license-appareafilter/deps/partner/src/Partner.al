// Neighbors of the List of [Enum] login cache gate (assumption partner-login-enum-list-cache): each cache below is a
// SingleInstance codeunit of this partner app with five Booleans, a List of [Enum] and a Label (NP Retail's set), and differs from the
// probe's codeunit "LT UL XA One" (corpus branch probe-login-cache-unchanged-list-9699) in one fact. Invented code.

enum 61500 "NL Module"
{
    Extensible = false;

    value(0; None) { }
    value(1; Retail) { }
}

enum 61501 "NL Open Module"
{
    value(0; None) { }
    value(1; Loyalty) { }
}

// Extended by an enumextension of NL Main.
enum 61509 "NL Extended Module"
{
    Extensible = true;

    value(0; None) { }
    value(1; Retail) { }
}

table 61520 "NL Log"
{
    fields
    {
        field(1; K; Code[20]) { }
    }

    keys
    {
        key(PK; K) { }
    }
}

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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61503 "NL Filled"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Open Module"];
        Closed: List of [Enum "NL Module"];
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Open Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61504 "NL Foreign Enum"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Platform Kind"];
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Platform Kind".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61505 "NL Integer Too"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Module"];
        Known: Boolean;
        Taken: Boolean;
        Count: Integer;
        KeyLbl: Label 'NL.Key', Locked = true;

    procedure Decide()
    begin
        if not Decided then begin
            Filtered := false;
            Decided := true;
        end;
    end;

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61506 "NL Comment Label"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Module"];
        Known: Boolean;
        Taken: Boolean;
        KeyLbl: Label 'NL key', Comment = 'A key';

    procedure Decide()
    begin
        if not Decided then begin
            Filtered := false;
            Decided := true;
        end;
    end;

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61507 "NL Insert Raise"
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61508 "NL Two Subs"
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61510 "NL Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Untouched: Codeunit "NL Untouched";
        Filled: Codeunit "NL Filled";
        ForeignEnum: Codeunit "NL Foreign Enum";
        IntegerToo: Codeunit "NL Integer Too";
        CommentLabel: Codeunit "NL Comment Label";
        TwoSubs: Codeunit "NL Two Subs";
        ExtendedEnum: Codeunit "NL Extended Enum";
        SixBooleans: Codeunit "NL Six Booleans";
        ThreeLists: Codeunit "NL Three Lists";
        Log: Record "NL Log";
    begin
        Untouched.Decide();
        Filled.Decide();
        Filled.Fill();
        ForeignEnum.Decide();
        IntegerToo.Decide();
        CommentLabel.Decide();
        TwoSubs.Decide();
        ExtendedEnum.Decide();
        SixBooleans.Decide();
        ThreeLists.Decide();
        Log.K := Format(Log.Count());
        if Log.Insert() then;
    end;
}

codeunit 61511 "NL Login Second"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        TwoSubs: Codeunit "NL Two Subs";
        AskFill: Codeunit "NL Ask Fill";
    begin
        TwoSubs.Fill();
        AskFill.Decide();
    end;
}

codeunit 61512 "NL Insert Watch"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure AfterInsert(RecRef: RecordRef)
    var
        InsertRaise: Codeunit "NL Insert Raise";
    begin
        if RecRef.Number = Database::"NL Log" then
            InsertRaise.Decide();
    end;
}

codeunit 61513 "NL Extended Enum"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Extended Module"];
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Extended Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61514 "NL Ask Fill"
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

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61515 "NL Six Booleans"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Module"];
        Known: Boolean;
        Taken: Boolean;
        Sixth: Boolean;
        KeyLbl: Label 'NL.Key', Locked = true;

    procedure Decide()
    begin
        if not Decided then begin
            Filtered := false;
            Decided := true;
        end;
    end;

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

codeunit 61516 "NL Three Lists"
{
    SingleInstance = true;

    var
        Resolving: Boolean;
        Filtered: Boolean;
        Decided: Boolean;
        Modules: List of [Enum "NL Module"];
        Known: Boolean;
        Taken: Boolean;
        More: List of [Enum "NL Module"];
        Most: List of [Enum "NL Module"];
        KeyLbl: Label 'NL.Key', Locked = true;

    procedure Decide()
    begin
        if not Decided then begin
            Filtered := false;
            Decided := true;
        end;
    end;

    procedure Fill()
    begin
        Modules.Add(Enum::"NL Module".FromInteger(1));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count()));
    end;
}

// Fills "NL Ask Fill" in the setup ask of "NL Log", which NL Login inserts (review round 1 of PR 9727, H1).
codeunit 61517 "NL Ask Filler"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        AskFill: Codeunit "NL Ask Fill";
    begin
        if TableId = Database::"NL Log" then
            AskFill.Fill();
    end;
}
