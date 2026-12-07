// Neighbors of the two sites of al-runner issue 6924 (reporter's comment of 2026-12-07).
// Site A: a field OnValidate calls a table procedure that raises an integration event (var Rec, var IsHandled); the
// subscriber calls a table extension procedure on the record, which hands Rec and xRec by var to a codeunit that reads
// xRec. Site B: a subscriber of the OnAfterValidateEvent or OnBeforeValidateEvent of a table extension field calls a
// procedure of the base table that reads xRec.
table 56300 "NXS Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Val; Code[20])
        {
            trigger OnValidate()
            begin
                CheckProc();
            end;
        }
        field(3; Region; Code[10])
        {
            trigger OnValidate()
            begin
                if Region <> xRec.Region then
                    CheckProc();
            end;
        }
        field(4; Name; Text[30]) { }
        field(5; Plain; Code[20]) { }
        field(6; Full; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(6);
            end;
        }
        field(7; OnlyRec; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(7);
            end;
        }
        field(8; Skip; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(8);
            end;
        }
        field(9; Two; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(9);
            end;
        }
        field(10; Man; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(10);
            end;
        }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Name = '' then
            Name := 'INS';
    end;

    procedure CheckProc()
    var
        IsHandled: Boolean;
    begin
        IsHandled := false;
        OnBeforeCheck(Rec, IsHandled, CurrFieldNo);
        if IsHandled then
            exit;
    end;

    procedure RaiseProc(Which: Integer)
    var
        IsHandled: Boolean;
    begin
        case Which of
            6:
                OnFull(Rec, IsHandled, CurrFieldNo);
            7:
                OnOnlyRec(Rec, IsHandled, CurrFieldNo);
            8:
                OnSkip(Rec, IsHandled, CurrFieldNo);
            9:
                OnTwo(Rec, IsHandled, CurrFieldNo);
            10:
                OnMan(Rec, IsHandled, CurrFieldNo);
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Put(Log.Fmt(xRec));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeCheck(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFull(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOnlyRec(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSkip(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTwo(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMan(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;
}

tableextension 56301 "NXS Row Ext" extends "NXS Row"
{
    fields
    {
        field(56300; "Ext Plain"; Code[20]) { }
        field(56301; "Ext Trig"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(56302; "Ext Before"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }

    procedure HandOn()
    var
        Reader: Codeunit "NXS Reader";
    begin
        Reader.Read(Rec, xRec);
    end;
}

codeunit 56302 "NXS Log"
{
    SingleInstance = true;

    var
        Got: Text;

    procedure Reset()
    begin
        Got := '';
    end;

    procedure Put(Value: Text)
    begin
        Got += Value + ';';
    end;

    procedure Value(): Text
    begin
        exit(Got);
    end;

    procedure Fmt(Row: Record "NXS Row"): Text
    begin
        exit(Row.Val + '/' + Row.Region + '/' + Row.Name + '/' + Row.Plain + '/' + Row."Ext Plain" + '/' + Row."Ext Trig" + '/' + Row."Ext Before");
    end;
}

codeunit 56303 "NXS Reader"
{
    procedure Read(var Row: Record "NXS Row"; var xRow: Record "NXS Row")
    begin
        DoRead(Row, xRow);
    end;

    local procedure DoRead(var Row: Record "NXS Row"; var xRow: Record "NXS Row")
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Put(Log.Fmt(xRow));
    end;
}

codeunit 56304 "NXS Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnBeforeCheck', '', false, false)]
    local procedure BeforeCheck(var Row: Record "NXS Row"; var IsHandled: Boolean)
    begin
        Row.HandOn();
        IsHandled := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnFull', '', false, false)]
    local procedure Full(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
        Row.HandOn();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnOnlyRec', '', false, false)]
    local procedure OnlyRec(var Row: Record "NXS Row")
    begin
        Row.HandOn();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnSkip', '', false, false)]
    local procedure Skip(var Row: Record "NXS Row"; CallingFieldNo: Integer)
    begin
        Row.HandOn();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwo', '', false, false)]
    local procedure Two(var Row: Record "NXS Row"; var IsHandled: Boolean)
    begin
        Row.HandOn();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnAfterValidateEvent', 'Ext Trig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NXS Row"; var xRec: Record "NXS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NXS Row"; var xRec: Record "NXS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnBeforeValidateEvent', 'Ext Before', false, false)]
    local procedure BeforeExtBefore(var Rec: Record "NXS Row"; var xRec: Record "NXS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnAfterValidateEvent', 'Plain', false, false)]
    local procedure AfterPlain(var Rec: Record "NXS Row"; var xRec: Record "NXS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX();
    end;
}

// The fixture of the reporter's suite: a library codeunit that inserts with Insert(true), validates and modifies.
codeunit 56305 "NXS Library"
{
    procedure CreateRow(var Row: Record "NXS Row")
    begin
        Row.Init();
        Row."Code" := 'L1';
        Row.Insert(true);
    end;

    procedure CreateRowWithAddress(var Row: Record "NXS Row")
    begin
        CreateRow(Row);
        Row.Validate(Name, 'LIB');
        Row.Validate(Region, 'BE');
        Row.Validate(Val, 'V1');
        Row.Modify(true);
    end;
}

// The second subscriber of OnTwo: it declares only the record and does nothing.
codeunit 56306 "NXS Subs Other"
{
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwo', '', false, false)]
    local procedure Two(var Row: Record "NXS Row")
    begin
    end;
}

// A manually bound subscriber that leaves out the trailing parameters.
codeunit 56307 "NXS Subs Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnMan', '', false, false)]
    local procedure Man(var Row: Record "NXS Row")
    begin
        Row.ReadX();
    end;
}
