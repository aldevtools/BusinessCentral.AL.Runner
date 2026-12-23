// A single Delete(true) / Insert(true) on another table, run inside DeleteAll, ModifyAll or a RecordRef method:
// the inner table's extension writes the view of Rec in OnBefore... and reads it on xRec in OnAfter... .
codeunit 52320 "NB3 Nest"
{
    SingleInstance = true;

    var
        Inner: Text;
        View: Text;
        Seen: Text;

    procedure Set(NewInner: Text; NewView: Text)
    begin
        Inner := NewInner;
        View := NewView;
        Seen := '';
    end;

    procedure GetView(): Text
    begin
        exit(View);
    end;

    procedure Log(Value: Text)
    begin
        Seen := Value;
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;

    procedure RunInner()
    var
        B: Record "NB3 Inner";
    begin
        if Inner = 'DEL' then begin
            B.Get(1);
            B.Delete(true);
        end;
        if Inner = 'INS' then begin
            B.Id := 2;
            B.Insert(true);
        end;
    end;
}

table 52320 "NB3 Outer"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Nest.RunInner();
    end;

    trigger OnModify()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Nest.RunInner();
    end;
}

table 52321 "NB3 Inner"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 52322 "NB3 Inner Ext" extends "NB3 Inner"
{
    trigger OnBeforeDelete()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        case Nest.GetView() of
            'KEY':
                Rec.SetCurrentKey(Name);
            'DESC':
                Rec.Ascending(false);
            'MARKED':
                Rec.MarkedOnly(true);
        end;
    end;

    trigger OnAfterDelete()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        case Nest.GetView() of
            'KEY':
                Nest.Log(xRec.CurrentKey());
            'DESC':
                Nest.Log(Format(xRec.Ascending()));
            'MARKED':
                Nest.Log(Format(xRec.MarkedOnly()));
        end;
    end;

    trigger OnBeforeInsert()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        case Nest.GetView() of
            'KEY':
                Rec.SetCurrentKey(Name);
            'DESC':
                Rec.Ascending(false);
            'MARKED':
                Rec.MarkedOnly(true);
        end;
    end;

    trigger OnAfterInsert()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        case Nest.GetView() of
            'KEY':
                Nest.Log(xRec.CurrentKey());
            'DESC':
                Nest.Log(Format(xRec.Ascending()));
            'MARKED':
                Nest.Log(Format(xRec.MarkedOnly()));
        end;
    end;
}
