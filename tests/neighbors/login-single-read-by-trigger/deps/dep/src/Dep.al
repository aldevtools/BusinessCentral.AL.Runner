// A login subscriber of another publisher fills SingleInstance holders. Subscribers of GetDatabaseTableTriggerSetup
// only read them: SH Holder by another codeunit's subscriber, SH Self by its own, SH Asked by yes/no and count
// questions, SH Cache Holder as in the reporter's repro (al-runner issue 10624). SH Fed is also written by a
// row-write subscriber; SH Fed Holder holds it.
table 50200 "SH Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50201 "SH Login Fresh"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50202 "SH Open Fresh"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

interface "SH Cache"
{
    procedure Touch();
    procedure Count(): Integer;
}

codeunit 50200 "SH Cache Impl" implements "SH Cache"
{
    SingleInstance = true;

    var
        Touches: Integer;

    procedure Touch()
    begin
        Touches += 1;
    end;

    procedure Count(): Integer
    begin
        exit(Touches);
    end;
}

codeunit 50201 "SH Holder"
{
    SingleInstance = true;

    var
        ActiveCache: Interface "SH Cache";
        Names: Dictionary of [Text, Text];
        TempRow: Record "SH Row" temporary;
        IsSet: Boolean;

    procedure Fill()
    var
        Impl: Codeunit "SH Cache Impl";
    begin
        if IsSet then
            exit;
        ActiveCache := Impl;
        ActiveCache.Touch();
        Names.Add('k', 'login');
        TempRow."No." := 1;
        TempRow.Name := 'one';
        TempRow.Insert();
        TempRow."No." := 2;
        TempRow.Name := 'two';
        TempRow.Insert();
        IsSet := true;
    end;

    procedure Dump(): Text
    begin
        if not IsSet then
            exit('not set');
        exit('count=' + Format(ActiveCache.Count()) + ' dict=' + Format(Names.Count()) + '/' + Names.Get('k') + ' temp=' + Format(TempRow.Count()) + '/' + TempRow.Name);
    end;

    procedure Change()
    begin
        ActiveCache.Touch();
        Names.Set('k', 'test');
        TempRow."No." := 3;
        TempRow.Name := 'three';
        TempRow.Insert();
    end;
}

codeunit 50202 "SH Self"
{
    SingleInstance = true;

    var
        ActiveCache: Interface "SH Cache";
        Names: Dictionary of [Text, Text];
        TempRow: Record "SH Row" temporary;
        IsSet: Boolean;

    procedure Fill()
    var
        Impl: Codeunit "SH Cache Impl";
    begin
        if IsSet then
            exit;
        ActiveCache := Impl;
        Names.Add('k', 'login');
        TempRow."No." := 1;
        TempRow.Name := 'one';
        TempRow.Insert();
        IsSet := true;
    end;

    procedure Dump(): Text
    begin
        if not IsSet then
            exit('not set');
        exit('count=' + Format(ActiveCache.Count()) + ' dict=' + Format(Names.Count()) + '/' + Names.Get('k') + ' temp=' + Format(TempRow.Count()) + '/' + TempRow.Name);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Codeunit "SH Log";
    begin
        Log.Self(TableId, Dump());
    end;
}

codeunit 50203 "SH Asked"
{
    SingleInstance = true;

    var
        Names: Dictionary of [Text, Text];
        Codes: List of [Code[20]];
        IsSet: Boolean;

    procedure Fill()
    begin
        if IsSet then
            exit;
        Names.Add('k', 'login');
        Codes.Add('A');
        IsSet := true;
    end;

    procedure Questions(): Text
    begin
        exit(Format(IsSet) + ' ' + Format(Names.Count()) + ' ' + Format(Names.ContainsKey('k')) + ' ' + Format(Codes.Contains('A')));
    end;

    procedure Dump(): Text
    begin
        exit(Questions() + ' ' + Names.Get('k') + ' ' + Codes.Get(1));
    end;
}

// The repro's own implementation: its touch count must not add to the other holders'.
codeunit 50211 "SH Repro Impl" implements "SH Cache"
{
    SingleInstance = true;

    var
        Touches: Integer;

    procedure Touch()
    begin
        Touches += 1;
    end;

    procedure Count(): Integer
    begin
        exit(Touches);
    end;
}

codeunit 50204 "SH Cache Holder"
{
    SingleInstance = true;

    var
        ActiveCache: Interface "SH Cache";
        IsSet: Boolean;

    procedure Get(): Interface "SH Cache"
    var
        Impl: Codeunit "SH Repro Impl";
    begin
        if not IsSet then begin
            ActiveCache := Impl;
            IsSet := true;
        end;
        exit(ActiveCache);
    end;

    procedure WasSet(): Boolean
    begin
        exit(IsSet);
    end;
}

codeunit 50205 "SH Log"
{
    SingleInstance = true;

    var
        Texts: Text;

    procedure Holder(TableId: Integer; Dump: Text)
    begin
        Note('H', TableId, Dump);
    end;

    procedure Self(TableId: Integer; Dump: Text)
    begin
        Note('S', TableId, Dump);
    end;

    local procedure Note(Who: Text; TableId: Integer; Dump: Text)
    begin
        case TableId of
            Database::"SH Login Fresh":
                Texts += Who + ' login: ' + Dump + '; ';
            Database::"SH Open Fresh":
                Texts += Who + ' open: ' + Dump + '; ';
            50250:
                Texts += Who + ' test: ' + Dump + '; ';
        end;
    end;

    procedure Report(): Text
    begin
        exit(Texts);
    end;
}

codeunit 50206 "SH Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Hold: Codeunit "SH Holder";
        Asked: Codeunit "SH Asked";
        CacheHolder: Codeunit "SH Cache Holder";
        Log: Codeunit "SH Log";
    begin
        Log.Holder(TableId, Hold.Dump());
        if Asked.Questions() = '' then;
        if CacheHolder.WasSet() then;
    end;
}

codeunit 50207 "SH Fed"
{
    SingleInstance = true;

    var
        Names: Dictionary of [Text, Text];
        Writes: Dictionary of [Text, Text];

    procedure Fill()
    begin
        if not Names.ContainsKey('k') then
            Names.Add('k', 'login');
    end;

    procedure Dump(): Text
    begin
        exit('dict=' + Format(Names.Count()) + ' writes=' + Format(Writes.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    begin
        Writes.Set(Format(RecRef.Number), 'written');
    end;
}

codeunit 50208 "SH Fed Holder"
{
    SingleInstance = true;

    var
        Held: Codeunit "SH Fed";
        Filled: Integer;

    procedure Fill()
    begin
        Held.Fill();
        Filled += 1;
    end;

    procedure GetFilled(): Integer
    begin
        exit(Filled);
    end;

    procedure Dump(): Text
    begin
        exit(Held.Dump());
    end;
}

codeunit 50209 "SH Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    var
        Hold: Codeunit "SH Holder";
        Own: Codeunit "SH Self";
        Asked: Codeunit "SH Asked";
        CacheHolder: Codeunit "SH Cache Holder";
        FedHolder: Codeunit "SH Fed Holder";
        Fresh: Record "SH Login Fresh";
    begin
        Hold.Fill();
        Own.Fill();
        Asked.Fill();
        CacheHolder.Get().Touch();
        FedHolder.Fill();
        Fresh."No." := SessionId();
        if Fresh.Insert() then;
    end;
}

codeunit 50210 "SH Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    var
        Fresh: Record "SH Open Fresh";
    begin
        Fresh."No." := SessionId();
        if Fresh.Insert() then;
    end;
}
