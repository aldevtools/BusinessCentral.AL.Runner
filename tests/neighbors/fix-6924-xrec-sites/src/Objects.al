// Neighbors of al-runner issue 6924 (reporter's comment of 2026-12-07): a field OnValidate calls a table procedure that
// raises an integration event (var Rec, var IsHandled); the subscriber calls a table extension procedure on the record,
// which hands Rec and xRec by var to a codeunit that reads xRec.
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
        field(12; TwoUnbound; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(12);
            end;
        }
        field(13; TwoUnboundFull; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(13);
            end;
        }
        field(14; OneUnbound; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(14);
            end;
        }
        field(15; RecUnbound; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(15);
            end;
        }
        field(16; RecFullUnbound; Code[20])
        {
            trigger OnValidate()
            begin
                RaiseProc(16);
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
            12:
                OnTwoUnbound(Rec, IsHandled, CurrFieldNo);
            13:
                OnTwoUnboundFull(Rec, IsHandled, CurrFieldNo);
            14:
                OnOneUnbound(Rec, IsHandled, CurrFieldNo);
            15:
                OnRecUnbound(Rec, IsHandled, CurrFieldNo);
            16:
                OnRecFullUnbound(Rec, IsHandled, CurrFieldNo);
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
    local procedure OnTwoUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTwoUnboundFull(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOneUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRecUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRecFullUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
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

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnbound', '', false, false)]
    local procedure TwoUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean)
    begin
        Row.HandOn();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnboundFull', '', false, false)]
    local procedure TwoUnboundFull(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
        Row.HandOn();
    end;
    // One running subscriber that leaves out the trailing parameter, next to an unbound manual one.
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnOneUnbound', '', false, false)]
    local procedure OneUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean)
    begin
        Row.HandOn();
    end;

    // One running subscriber that declares only the record, next to an unbound manual one.
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnRecUnbound', '', false, false)]
    local procedure RecUnbound(var Row: Record "NXS Row")
    begin
        Row.HandOn();
    end;

    // The reader declares all parameters; the other running subscriber (NXS Subs Other Unbound) declares only the record.
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnRecFullUnbound', '', false, false)]
    local procedure RecFullUnbound(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
        Row.HandOn();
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

// The second subscriber of OnTwoUnbound, OnTwoUnboundFull and OnRecFullUnbound.
codeunit 56330 "NXS Subs Other Unbound"
{
    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnRecFullUnbound', '', false, false)]
    local procedure RecFullUnbound(var Row: Record "NXS Row")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnbound', '', false, false)]
    local procedure TwoUnbound(var Row: Record "NXS Row")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnboundFull', '', false, false)]
    local procedure TwoUnboundFull(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
    end;
}

// Manually bound subscribers of the same events, bound by no test but one.
codeunit 56331 "NXS Subs Unbound"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnOneUnbound', '', false, false)]
    local procedure OneUnbound(var Row: Record "NXS Row")
    begin
        Row.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnRecUnbound', '', false, false)]
    local procedure RecUnbound(var Row: Record "NXS Row")
    begin
        Row.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnRecFullUnbound', '', false, false)]
    local procedure RecFullUnbound(var Row: Record "NXS Row")
    begin
        Row.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnbound', '', false, false)]
    local procedure TwoUnbound(var Row: Record "NXS Row")
    begin
        Row.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Row", 'OnTwoUnboundFull', '', false, false)]
    local procedure TwoUnboundFull(var Row: Record "NXS Row"; var IsHandled: Boolean; CallingFieldNo: Integer)
    begin
        Row.ReadX();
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

// Round 1 of the review: the test methods with [HandlerFunctions] on the chains the xRec paths serve for the bare [Test]
// (corpus record/validate/XRecTableProcThroughCodeunit.al: a field trigger, a table procedure and a write trigger that call a
// codeunit that calls a table procedure on the record; XRecTableProcThroughSubscriber.al: a subscriber of the OnAfterValidateEvent
// of a base field with an OnValidate trigger). Each logs what the table procedure read of xRec.Value.
table 56314 "NXS Chain"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Integer)
        {
            trigger OnValidate()
            var
                Cfg: Codeunit "NXS Chain Cfg";
                Mover: Codeunit "NXS Chain Mover";
            begin
                case Cfg.Mode() of
                    'direct':
                        Mover.Handle(Rec);
                    'tproc':
                        CallPlain();
                end;
            end;
        }
        field(3; Other; Integer)
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnModify()
    var
        Cfg: Codeunit "NXS Chain Cfg";
    begin
        RunWriteTrigger(Cfg.Mode());
    end;

    local procedure RunWriteTrigger(Mode: Text)
    begin
        if Mode = 'mod-cu' then
            CallPlain();
    end;

    procedure ProcRead(Tag: Text)
    var
        Cfg: Codeunit "NXS Chain Cfg";
    begin
        Cfg.Add(Tag + ' x=' + Format(xRec.Value));
    end;

    local procedure CallPlain()
    var
        Mover: Codeunit "NXS Chain Mover";
    begin
        Mover.Handle(Rec);
    end;
}

codeunit 56315 "NXS Chain Cfg"
{
    SingleInstance = true;

    var
        CurMode: Text;
        Got: Text;

    procedure Set(NewMode: Text)
    begin
        CurMode := NewMode;
        Got := '';
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Value: Text)
    begin
        Got += Value + ';';
    end;

    procedure Value(): Text
    begin
        exit(Got);
    end;
}

codeunit 56316 "NXS Chain Mover"
{
    procedure Handle(var Row: Record "NXS Chain")
    begin
        Row.ProcRead('C');
    end;
}

codeunit 56317 "NXS Chain Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXS Chain", 'OnAfterValidateEvent', 'Other', false, false)]
    local procedure AfterOther(var Rec: Record "NXS Chain"; var xRec: Record "NXS Chain"; CurrFieldNo: Integer)
    begin
        Rec.ProcRead('S');
    end;
}
