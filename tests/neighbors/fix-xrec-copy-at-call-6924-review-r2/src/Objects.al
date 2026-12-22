// Shapes of the review of PR 10280, round 2: xRec's filters after a filter act or an act outside the measured ones, in
// Insert, Delete and Modify (corpus PR 1938 XRecCallShapesTests.al header: xRec's filters are Rec's at the moment of the read).
table 52800 "RV2 Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV2 Log";

    trigger OnInsert()
    begin
        case Log.Mode() of
            'locktable':
                begin
                    Rec.LockTable();
                    Rec.SetRange(V, 'b');
                end;
            'fg':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.FilterGroup(2);
                    Rec.SetRange(V, 'g');
                    Rec.FilterGroup(0);
                end;
        end;
        Log.Add('TI=' + xRec.GetFilters());
    end;

    trigger OnModify()
    var
        Other: Record "RV2 Row";
    begin
        if Log.Mode() = '' then
            exit;
        Rec.SetRange(V, 'a');
        case Log.Mode() of
            'm_sck':
                Rec.SetCurrentKey(V);
            'm_reset':
                Rec.Reset();
            'm_fg':
                begin
                    Rec.FilterGroup(2);
                    Rec.SetRange(V, 'g');
                    Rec.FilterGroup(0);
                end;
            'm_setfilter':
                Rec.SetFilter(V, 's*');
            'm_copyfilters':
                begin
                    Other.SetRange(K, 'K1');
                    Rec.CopyFilters(Other);
                end;
        end;
        Log.Add('Fa=' + xRec.GetFilters());
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
    end;

    trigger OnDelete()
    begin
        Log.Add('TD=' + xRec.GetFilters());
    end;
}

tableextension 52801 "RV2 Row Ext" extends "RV2 Row"
{
    trigger OnBeforeInsert()
    begin
        case Log.Mode() of
            'sck':
                begin
                    Rec.SetCurrentKey(K);
                    Rec.SetRange(V, 'b');
                end;
            'plain':
                Rec.SetRange(V, 'b');
        end;
        Log.Add('EB=' + xRec.GetFilters());
    end;

    trigger OnInsert()
    begin
        Log.Add('EI=' + xRec.GetFilters());
    end;

    trigger OnBeforeDelete()
    begin
        if Log.Mode() = 'sck' then begin
            Rec.SetCurrentKey(K);
            Rec.SetRange(V, 'b');
        end;
        Log.Add('EBD=' + xRec.GetFilters());
    end;

    trigger OnDelete()
    begin
        Log.Add('ED=' + xRec.GetFilters());
    end;

    var
        Log: Codeunit "RV2 Log";
}

table 52802 "RV2 Plain"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV2 Log";

    trigger OnInsert()
    begin
        Log.Add('TI=' + xRec.GetFilters());
    end;
}

codeunit 52803 "RV2 Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        M: Text;

    procedure Add(L: Text)
    begin
        Lines += L + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        M := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(M);
    end;
}

codeunit 52805 "RV2 Subs"
{
    var
        Log: Codeunit "RV2 Log";

    [EventSubscriber(ObjectType::Table, Database::"RV2 Plain", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertPlain(var Rec: Record "RV2 Plain"; RunTrigger: Boolean)
    begin
        if Log.Mode() = 'sub' then begin
            Rec.SetCurrentKey(K);
            Rec.SetRange(V, 'b');
        end;
    end;
}
