// Neighbors of the call of a table without table extensions (insert_delete_xrec.rs `Session::insert_delete_call`,
// ExtXrecMiss::NoExtensionTrigger): the table's own trigger hands its xRec to the call, so a procedure it calls on Rec and the
// OnValidate of a Validate it runs get the copy at the call; the subscribers and a row of DeleteAll keep main's xRec.
table 52800 "NXE Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
        field(3; Mode; Text[30]) { }
        field(4; W; Text[30])
        {
            trigger OnValidate()
            begin
                Log.Add('W x=' + xRec.V);
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "NXE Log";

    trigger OnInsert()
    begin
        if Mode = 'modifyhere' then
            Rec.Modify();
        Dispatch('T.I');
    end;

    trigger OnDelete()
    begin
        Dispatch('T.D');
    end;

    local procedure Dispatch(Tag: Text)
    begin
        case Mode of
            'proc':
                Log.Add(Tag + ' p=' + Rec.ReadXRec());
            'validate':
                Rec.Validate(W, 'w');
            'modify':
                Rec.Modify();
        end;
    end;

    procedure ReadXRec(): Text
    begin
        exit(xRec.V);
    end;
}

codeunit 52801 "NXE Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        SubsOn: Boolean;

    procedure Add(L: Text)
    begin
        Lines += L + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset(NewSubs: Boolean)
    begin
        Lines := '';
        SubsOn := NewSubs;
    end;

    procedure Subs(): Boolean
    begin
        exit(SubsOn);
    end;
}

codeunit 52802 "NXE Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXE Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BD(var Rec: Record "NXE Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXE Log";
    begin
        if Log.Subs() then
            Log.Add('S.BD p=' + Rec.ReadXRec());
    end;
}
