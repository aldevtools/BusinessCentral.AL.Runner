// Neighbors of the two setup-ask cells of corpus PR 1869 (al-vm setup_ask_cells.rs) and of the login image's JSON tree and
// login-set IsolatedStorage keys (al-vm login_image/json.rs, session_fields.rs). One table per test, so each ask is a
// table's first in the session.
table 52700 "NM Target" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52701 "NM Log" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52702 "NM ModTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52703 "NM ModLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } field(2; Hits; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52704 "NM DelTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52705 "NM DelLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52706 "NM TempTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52707 "NM MsTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52708 "NM Boom" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } field(2; Txt; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52709 "NM Boom2" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } field(2; Txt; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52710 "NM InstTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52711 "NM InstLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52712 "NM Result" { DataClassification = SystemMetadata; fields { field(1; Code; Code[20]) { } field(2; Val; Text[250]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 52713 "NM Login Row" { DataClassification = SystemMetadata; fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } } keys { key(PK; "Entry No.") { Clustered = true; } } }
table 52715 "NM TmpLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52716 "NM RRTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52717 "NM RRLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52718 "NM RTTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52719 "NM RTLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52720 "NM BoomRR" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52721 "NM BoomRT" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52723 "NM BoomRun" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52724 "NM BoomDel" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52725 "NM BoomGet" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52726 "NM BoomRV" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52727 "NM RVTarget" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52728 "NM RVLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52729 "NM BoomNext" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52730 "NM BoomHelp" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52714 "NM Boom3" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }

// How often the setup of each table was asked in this session.
codeunit 52720 "NM Asks"
{
    SingleInstance = true;

    var
        Counts: Dictionary of [Integer, Integer];
        InAsk: Boolean;

    procedure Note(TableId: Integer)
    var
        N: Integer;
    begin
        if Counts.Get(TableId, N) then;
        Counts.Set(TableId, N + 1);
    end;

    procedure Count(TableId: Integer) N: Integer
    begin
        if Counts.Get(TableId, N) then;
    end;

    procedure Enter(): Boolean
    begin
        if InAsk then
            exit(false);
        InAsk := true;
        exit(true);
    end;

    procedure Leave()
    begin
        InAsk := false;
    end;
}

codeunit 52721 "NM Ask Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Asks: Codeunit "NM Asks";
        Log: Record "NM Log";
        ModLog: Record "NM ModLog";
        DelLog: Record "NM DelLog";
        TmpLog: Record "NM TmpLog" temporary;
        RTLog: Record "NM RTLog";
        RR: RecordRef;
        Res: Record "NM Result";
        MsLog: Record "NM MS Log";
        InstLog: Record "NM InstLog";
        RVLog: Record "NM RVLog";
    begin
        Asks.Note(TableId);
        if TableId in [Database::"NM Boom", Database::"NM Boom2", Database::"NM Boom3", Database::"NM BoomRR", Database::"NM BoomRT",
                       Database::"NM BoomRun", Database::"NM BoomDel", Database::"NM BoomRV", Database::"NM BoomNext",
                       Database::"NM BoomHelp"] then
            Error('NM ask failed for %1', TableId);
        // A runtime error in the ask (code DB:RecordNotFound), not an Error statement.
        if TableId = Database::"NM BoomGet" then
            Res.Get('NO SUCH ROW');
        if not Asks.Enter() then
            exit;
        case TableId of
            Database::"NM Target":
                begin
                    Log."No." := 1;
                    Log.Insert();
                end;
            Database::"NM ModTarget":
                if ModLog.Get(1) then begin
                    ModLog.Hits += 1;
                    ModLog.Modify();
                end;
            Database::"NM DelTarget":
                if DelLog.Get(1) then
                    DelLog.Delete();
            Database::"NM TempTarget":
                begin
                    TmpLog."No." := 1;
                    TmpLog.Insert();
                end;
            Database::"NM RRTarget":
                begin
                    RR.Open(Database::"NM RRLog");
                    RR.Field(1).Value := 1;
                    RR.Insert();
                    RR.Close();
                end;
            Database::"NM RTTarget":
                begin
                    RTLog."No." := 1;
                    RTLog.Insert(true);
                end;
            Database::"NM MsTarget":
                begin
                    MsLog."No." := 1;
                    MsLog.Insert();
                end;
            Database::"NM RVTarget":
                begin
                    RVLog."No." := 1;
                    if RVLog.Insert() then;
                end;
            Database::"NM InstTarget":
                begin
                    InstLog."No." := 1;
                    InstLog.Insert();
                end;
        end;
        Asks.Leave();
    end;
}

codeunit 52722 "NM Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

// The install session: an Insert inside the ask of another table (not a measured cell: install sessions ask as before).
codeunit 52723 "NM Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Target: Record "NM InstTarget";
        Res: Record "NM Result";
        Asks: Codeunit "NM Asks";
    begin
        Target."No." := 1;
        Target.Insert();
        Res.Code := 'INSTLOG';
        Res.Val := Format(Asks.Count(Database::"NM InstLog"));
        Res.Insert();
    end;
}

// The login (raised by System Application's login code): a JSON tree and an IsolatedStorage key.
codeunit 52724 "NM Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "NM Login Row";
        Holder: Codeunit "NM Login Holder";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Init();
        Row.Insert();
        Holder.Fill();
        IsolatedStorage.Set('nmKey', 'v1', DataScope::Module);
    end;
}

codeunit 52725 "NM Login Holder"
{
    SingleInstance = true;

    var
        Obj: JsonObject;
        IntV: Integer;

    procedure Fill()
    var
        Arr: JsonArray;
    begin
        Obj.Add('a', 1);
        Arr.Add('x');
        Obj.Add('arr', Arr);
        IntV := 1;
    end;

    procedure SetInt(V: Integer)
    begin
        IntV := V;
    end;

    procedure Int(): Integer
    begin
        exit(IntV);
    end;

    procedure AddThroughToken(V: Text)
    var
        Tok: JsonToken;
    begin
        Obj.Get('arr', Tok);
        Tok.AsArray().Add(V);
    end;

    procedure Text() T: Text
    begin
        Obj.WriteTo(T);
    end;
}

// Runs the first Insert of "NM BoomRun" for a test that traps its error with `if Codeunit.Run`.
codeunit 52726 "NM Boom Runner"
{
    trigger OnRun()
    var
        Boom: Record "NM BoomRun";
    begin
        Boom."No." := 1;
        Boom.Insert();
    end;
}
