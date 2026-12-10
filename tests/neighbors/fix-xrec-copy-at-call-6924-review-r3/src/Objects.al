// Shapes of the review of PR 10280, round 3: xRec's view (filters and current filter group) read inside filter group 2 in
// Insert, Delete and Modify triggers (corpus PR 1938
// XRecCallShapesTests.al header: xRec.FilterGroup() is 2 like Rec's and both read the filters of group 2).
table 52900 "RV3 Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV3 Log";

    trigger OnInsert()
    begin
        if Log.Mode() <> 'fg' then
            exit;
        Rec.SetRange(V, 'a');
        Rec.FilterGroup(2);
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
        Log.Add('G2=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('F0=' + xRec.GetFilters());
        Log.Add('G0=' + Format(xRec.FilterGroup()));
    end;

    trigger OnModify()
    begin
        case Log.Mode() of
            'fg':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.FilterGroup(2);
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                    Log.Add('G2=' + Format(xRec.FilterGroup()));
                    Rec.FilterGroup(0);
                    Log.Add('F0=' + xRec.GetFilters());
                    Log.Add('G0=' + Format(xRec.FilterGroup()));
                end;
        end;
    end;

    trigger OnDelete()
    begin
        if Log.Mode() <> 'fg' then
            exit;
        Rec.SetRange(V, 'a');
        Rec.FilterGroup(2);
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
        Log.Add('G2=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('F0=' + xRec.GetFilters());
        Log.Add('G0=' + Format(xRec.FilterGroup()));
    end;
}

tableextension 52901 "RV3 Row Ext" extends "RV3 Row"
{
    trigger OnBeforeInsert()
    begin
        if Log.Mode() <> 'efg' then
            exit;
        Rec.SetRange(V, 'a');
        Rec.FilterGroup(2);
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
        Log.Add('G2=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('F0=' + xRec.GetFilters());
        Log.Add('G0=' + Format(xRec.FilterGroup()));
    end;

    trigger OnBeforeDelete()
    begin
        if Log.Mode() <> 'efg' then
            exit;
        Rec.SetRange(V, 'a');
        Rec.FilterGroup(2);
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
        Log.Add('G2=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('F0=' + xRec.GetFilters());
        Log.Add('G0=' + Format(xRec.FilterGroup()));
    end;

    var
        Log: Codeunit "RV3 Log";
}

table 52902 "RV3 Plain"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV3 Log";

    trigger OnInsert()
    begin
        Rec.SetRange(V, 'a');
        Rec.FilterGroup(2);
        Rec.SetRange(V, 'b');
        Log.Add('F2=' + xRec.GetFilters());
        Log.Add('G2=' + Format(xRec.FilterGroup()));
        Rec.FilterGroup(0);
        Log.Add('F0=' + xRec.GetFilters());
        Log.Add('G0=' + Format(xRec.FilterGroup()));
    end;
}

codeunit 52903 "RV3 Log"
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
