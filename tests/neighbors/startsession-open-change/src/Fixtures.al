table 50100 "NB SOC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50101 "NB SOC Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Txt; Text[250]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50102 "NB SOC Blob"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
        field(3; Data; Blob) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50103 "NB SOC Tool"
{
    procedure Val(PK: Code[10]): Text
    var
        R: Record "NB SOC Row";
    begin
        if R.Get(PK) then
            exit(R.Val);
        exit('none');
    end;

    // What SessionSettings.Init answers.
    procedure Init(): Text
    var
        SS: SessionSettings;
    begin
        SS.Init();
        exit(Format(SS.LanguageId()) + '/' + Format(SS.LocaleId()) + '/' + SS.TimeZone());
    end;

    procedure PersVal(): Text
    var
        P: Record "User Personalization";
    begin
        if P.Get(UserSecurityId()) then
            exit(Format(P."Language ID") + '/' + Format(P."Locale ID") + '/' + P."Time Zone");
        exit('none');
    end;

    procedure SetPers(Lang: Integer; Zone: Text[180])
    var
        P: Record "User Personalization";
    begin
        if not P.Get(UserSecurityId()) then begin
            P.Init();
            P."User SID" := UserSecurityId();
            P.Insert();
        end;
        P."Language ID" := Lang;
        P."Locale ID" := Lang;
        P."Time Zone" := Zone;
        P.Modify();
    end;

    procedure DeletePers()
    var
        P: Record "User Personalization";
    begin
        if P.Get(UserSecurityId()) then
            P.Delete();
    end;

    procedure AddRow(PK: Code[10]; NewVal: Text[30])
    var
        R: Record "NB SOC Row";
    begin
        R.PK := PK;
        R.Val := NewVal;
        R.Insert();
    end;

    procedure SetRow(PK: Code[10]; NewVal: Text[30])
    var
        R: Record "NB SOC Row";
    begin
        R.Get(PK);
        R.Val := NewVal;
        R.Modify();
    end;

    procedure Put(Name: Code[20]; Value: Text)
    var
        L: Record "NB SOC Log";
    begin
        L.PK := Name;
        L.Txt := CopyStr(Value, 1, MaxStrLen(L.Txt));
        L.Insert();
    end;

    procedure Take(Name: Code[20]): Text
    var
        L: Record "NB SOC Log";
    begin
        if L.Get(Name) then
            exit(L.Txt);
        exit('nothing');
    end;
}

// The codeunit of the started session: reads as the row MODE says and logs what it read.
codeunit 50104 "NB SOC Ran"
{
    trigger OnRun()
    var
        R: Record "NB SOC Row";
        B: Record "NB SOC Blob";
        Tool: Codeunit "NB SOC Tool";
        Ref: RecordRef;
        Mode: Text;
        S: Text;
        Id: Integer;
    begin
        Mode := Tool.Take('MODE');
        case Mode of
            'GETA':
                S := Tool.Val('A');
            'GETATWICE':
                S := Tool.Val('A') + ' ' + Tool.Val('A');
            'GETC':
                S := Tool.Val('C');
            'GETB':
                S := Tool.Val('B');
            'INIT':
                S := Tool.Init();
            'INITGET':
                S := Tool.Init() + ' ' + Tool.PersVal();
            'BOTH':
                S := Tool.Val('A') + ' ' + Tool.Init() + ' ' + Tool.PersVal();
            'NOTHING':
                S := 'not read';
            'BLOB':
                begin
                    B.Get('A');
                    S := B.Val;
                end;
            'GETAFAIL':
                begin
                    Tool.Put('READ', Tool.Val('A'));
                    Commit();
                    Tool.Put('GONE', 'not committed');
                    Error('planned in the session');
                end;
            'LOGTHENGET':
                begin
                    Tool.Put('FIRST', 'x');
                    S := Tool.Val('A');
                end;
            'FINDSET':
                if R.FindSet() then
                    repeat
                        S += R.PK + '=' + R.Val + ' ';
                    until R.Next() = 0;
            'FINDEQUAL':
                begin
                    R.PK := 'A';
                    R.Find('=');
                    S := R.Val;
                end;
            'COUNT':
                S := Format(R.Count());
            'REFGET':
                begin
                    Ref.Open(Database::"NB SOC Row");
                    R.PK := 'A';
                    Ref.Get(R.RecordId());
                    S := Format(Ref.Field(2).Value());
                end;
            'COMMITGET':
                begin
                    Tool.Put('FIRST', 'x');
                    Commit();
                    S := Tool.Val('A');
                end;
            'ROLLBACKGET':
                begin
                    asserterror Error('planned');
                    S := Tool.Val('A');
                end;
            'LATESTGET':
                begin
                    SelectLatestVersion();
                    S := Tool.Val('A');
                end;
            'UNCOMMITTEDGET':
                begin
                    R.ReadIsolation := IsolationLevel::ReadUncommitted;
                    R.Get('A');
                    S := R.Val;
                end;
            'LOADFIELDSGET':
                begin
                    R.SetLoadFields(Val);
                    R.Get('A');
                    S := R.Val;
                end;
            'FILTERGET':
                begin
                    R.SetRange(Val, 'x');
                    R.Get('A');
                    S := R.Val;
                end;
            'LOCKGET':
                begin
                    R.LockTable();
                    S := Tool.Val('B');
                end;
            'WRITEB':
                begin
                    Tool.SetRow('B', 'session');
                    S := 'written';
                end;
            'START':
                S := Format(StartSession(Id, Codeunit::"NB SOC Idle"));
        end;
        Tool.Put('READ', S);
    end;
}

codeunit 50105 "NB SOC Idle"
{
    trigger OnRun()
    begin
    end;
}
