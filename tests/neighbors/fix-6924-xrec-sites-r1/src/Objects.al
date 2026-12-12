// Round 1 of the review of the xRec sites (al-runner issue 6924, runner PR 10433): the three field kinds the new assumptions
// serve (a table extension field without OnValidate trigger, a table extension field with its own OnValidate trigger, a base
// field without OnValidate trigger) under every caller of the Validate and every record state. A subscriber of the
// OnAfterValidateEvent of the field calls a table procedure that reads xRec.
table 56350 "NXR Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Val; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; Plain; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    procedure ReadX()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Put('X x=' + Log.Fmt(xRec) + ' r=' + Log.Fmt(Rec));
    end;
}

tableextension 56351 "NXR Row Ext" extends "NXR Row"
{
    fields
    {
        field(56350; "Ext Plain"; Code[20]) { }
        field(56352; "Ext Before"; Code[20]) { }
        field(56351; "Ext Trig"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
}

codeunit 56352 "NXR Log"
{
    SingleInstance = true;

    var
        Got: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Got := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Put(Value: Text)
    begin
        Got += Value + ';';
    end;

    procedure Value(): Text
    begin
        exit(Got);
    end;

    procedure Fmt(Row: Record "NXR Row"): Text
    begin
        if CurMode = 'rename' then
            exit(Row."Code" + ':' + Row.Val + '/' + Row.Name + '/' + Row.Plain + '/' + Row."Ext Plain" + '/' + Row."Ext Trig");
        exit(Row.Val + '/' + Row.Name + '/' + Row.Plain + '/' + Row."Ext Plain" + '/' + Row."Ext Trig");
    end;
}

// The subscriber forms the cells of the kinds measured: three parameters in a codeunit that is not SingleInstance (the table
// extension fields), (var Rec; var xRec) in a SingleInstance codeunit (the base field).
codeunit 56353 "NXR Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NXR Row"; var xRec: Record "NXR Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Put('A x=' + Log.Fmt(xRec) + ' r=' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnBeforeValidateEvent', 'Ext Before', false, false)]
    local procedure BeforeExtBefore(var Rec: Record "NXR Row"; var xRec: Record "NXR Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Put('B x=' + Log.Fmt(xRec) + ' r=' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnAfterValidateEvent', 'Ext Trig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NXR Row"; var xRec: Record "NXR Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Put('A x=' + Log.Fmt(xRec) + ' r=' + Log.Fmt(Rec));
        Rec.ReadX();
    end;
}

codeunit 56354 "NXR Subs Single"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnAfterValidateEvent', 'Plain', false, false)]
    local procedure AfterPlain(var Rec: Record "NXR Row"; var xRec: Record "NXR Row")
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Put('A x=' + Log.Fmt(xRec) + ' r=' + Log.Fmt(Rec));
        Rec.ReadX();
    end;
}

// Validates a field of the record in the OnAfterModifyEvent of the table.
codeunit 56355 "NXR Modify Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NXR Row"; var xRec: Record "NXR Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXR Log";
    begin
        case Log.Mode() of
            'modify-ext-plain':
                Rec.Validate("Ext Plain", 'e1');
            'modify-ext-trig':
                Rec.Validate("Ext Trig", 't1');
            'modify-plain':
                Rec.Validate(Plain, 'p1');
        end;
    end;
}

page 56356 "NXR Card"
{
    PageType = Card;
    SourceTable = "NXR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Plain; Rec.Plain) { ApplicationArea = All; }
            field("Ext Plain"; Rec."Ext Plain") { ApplicationArea = All; }
            field("Ext Trig"; Rec."Ext Trig") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NXR Log";
                begin
                    case Log.Mode() of
                        'action-ext-plain':
                            Rec.Validate("Ext Plain", 'e1');
                        'action-ext-trig':
                            Rec.Validate("Ext Trig", 't1');
                        'action-plain':
                            Rec.Validate(Plain, 'p1');
                    end;
                end;
            }
        }
    }
}

// A table with a relation to the row's key: a Rename of the row rewrites its rows.
table 56359 "NXR Child"
{
    fields
    {
        field(1; Parent; Code[20]) { TableRelation = "NXR Row"."Code"; }
    }
    keys { key(PK; Parent) { Clustered = true; } }
}
