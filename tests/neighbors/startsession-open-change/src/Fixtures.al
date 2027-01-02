table 50100 "NB SOC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
        field(3; Amt; Decimal) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// FlowFields over the changed table.
table 50114 "NB SOC Holder"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Looked; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NB SOC Row".Val where(PK = field(PK)));
        }
        field(3; Summed; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB SOC Row".Amt);
        }
        field(4; Counted; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB SOC Row");
        }
        field(5; There; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("NB SOC Row" where(PK = field(PK)));
        }
        field(6; Averaged; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = average("NB SOC Row".Amt);
        }
        field(7; Least; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = min("NB SOC Row".Amt);
        }
        field(8; Most; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = max("NB SOC Row".Amt);
        }
        // Reads Looked, a FlowField over the changed table, on the way.
        field(9; Same; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB SOC Row" where(Val = field(Looked)));
        }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// FlowFields whose source rows are chosen by a FlowField over the changed table.
table 50116 "NB SOC Outer"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; ByNew; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB SOC Holder" where(Looked = const('new')));
        }
        field(3; ByOld; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB SOC Holder" where(Looked = const('old')));
        }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

page 50117 "NB SOC Temp Page"
{
    PageType = List;
    SourceTable = "NB SOC Holder";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(PK; Rec.PK) { ApplicationArea = All; }
                field(Looked; Rec.Looked) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.PK := 'A';
        Rec.Insert();
        Rec.FindFirst();
    end;
}

page 50118 "NB SOC Holder Page"
{
    PageType = List;
    SourceTable = "NB SOC Holder";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(PK; Rec.PK) { ApplicationArea = All; }
                field(Looked; Rec.Looked) { ApplicationArea = All; }
            }
        }
    }
}

// Lets the company open of the started session fail when the committed row MODE says so.
codeunit 50115 "NB SOC Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Tool: Codeunit "NB SOC Tool";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        case Tool.Take('MODE') of
            'OPENERROR':
                Error('planned in the open');
            'OPENWRITEERROR':
                begin
                    Tool.Put('GONE', 'not committed');
                    Error('planned in the open');
                end;
            'OPENCOMMITERROR':
                begin
                    Tool.Put('READ', 'open');
                    Commit();
                    Error('planned in the open');
                end;
            'OPENREADERROR':
                if Tool.Val('A') <> '' then
                    Error('planned in the open');
        end;
    end;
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
            'FAILNOW':
                begin
                    Tool.Put('GONE', 'not committed');
                    Error('planned in the session');
                end;
            'GETAFAILNOW':
                begin
                    S := Tool.Val('A');
                    Tool.Put('READ', S);
                    // Only a session that reads another value keeps what it logged.
                    if S <> 'old' then
                        Commit();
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

// The platform reads the holder sorted by the FlowField, not a record call of AL code.
report 50120 "NB SOC Sorted"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Holder; "NB SOC Holder")
        {
            trigger OnPreDataItem()
            begin
                SetCurrentKey(Looked);
            end;
        }
    }
}

// Calculates the FlowField of its holder itself, on export.
xmlport 50119 "NB SOC Export"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Holder; "NB SOC Holder")
            {
                fieldelement(PK; Holder.PK) { }
                fieldelement(Looked; Holder.Looked) { }
            }
        }
    }
}
