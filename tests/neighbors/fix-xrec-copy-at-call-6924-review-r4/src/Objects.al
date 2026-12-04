// Round 4 of the review of PR 10280: the cells of corpus PR 1938 XRecCallShapesLayoutTests.al ("XCS Layout Tests") on a table
// without table extensions ("RV4 Plain") and on a table whose five extensions declare no trigger ("RV4 Quiet"). Each test fails
// with the log when the runner's log differs from BC's (measured on local BC 27.5, 28.5 and 29.0). The objects are the corpus
// fixtures (XRecCallShapesLayoutObjects.al), renumbered; "RV4 Log" keeps the parts of "XCS Log" these triggers call.
table 52930 "RV4 Plain"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
        key(VKey; V) { }
    }

    var
        Log: Codeunit "RV4 Log";

    trigger OnInsert()
    begin
        if Log.XrAt('T.I') then begin
            case Log.Act() of
                1:
                    begin
                        xRec.SetRange(V, 'x');
                        Rec.SetRange(V, 'b');
                        xRec.SetRange(V);
                    end;
                2:
                    begin
                        xRec.FilterGroup(2);
                        Rec.SetRange(V, 'b');
                        xRec.FilterGroup(0);
                    end;
            end;
            Log.Add('x=' + xRec.GetFilters() + ' xg=' + Format(xRec.FilterGroup()) + ' r=' + Rec.GetFilters());
        end;
        if Log.XwAt('T.I') then begin
            xRec.SetRange(V, 'x');
            Log.Add('W x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            Rec.SetRange(V, 'b');
            Log.Add('B x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            xRec.MarkedOnly(true);
            Log.Add('M x=' + Format(xRec.MarkedOnly()) + ' r=' + Format(Rec.MarkedOnly()));
        end;
        if Log.FltAt('T.I') then begin
            Rec.SetRange(V, 'a');
            Log.Add('F1=' + xRec.GetFilters());
            case Log.Act() of
                7:
                    Rec.FilterGroup(2);
                else
                    Rec.SetCurrentKey(V);
            end;
            Rec.SetRange(V, 'b');
            Log.Add('F2=' + xRec.GetFilters());
            if Log.Act() = 7 then begin
                Log.Add('R2=' + Rec.GetFilters());
                Log.Add('G2 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
                Rec.FilterGroup(0);
                Log.Add('F0=' + xRec.GetFilters());
                Log.Add('R0=' + Rec.GetFilters());
                Log.Add('G0 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
            end;
            Log.Add('X=' + xRec.K + '/' + xRec.V);
            Log.Add('P=' + ProcX());
        end;
    end;

    trigger OnModify()
    begin
        if Log.XrAt('T.M') then begin
            case Log.Act() of
                1:
                    begin
                        xRec.SetRange(V, 'x');
                        Rec.SetRange(V, 'b');
                        xRec.SetRange(V);
                    end;
                2:
                    begin
                        xRec.FilterGroup(2);
                        Rec.SetRange(V, 'b');
                        xRec.FilterGroup(0);
                    end;
            end;
            Log.Add('x=' + xRec.GetFilters() + ' xg=' + Format(xRec.FilterGroup()) + ' r=' + Rec.GetFilters());
        end;
        if Log.XwAt('T.M') then begin
            xRec.SetRange(V, 'x');
            Log.Add('W x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            Rec.SetRange(V, 'b');
            Log.Add('B x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            xRec.MarkedOnly(true);
            Log.Add('M x=' + Format(xRec.MarkedOnly()) + ' r=' + Format(Rec.MarkedOnly()));
        end;
        if Log.FgAt('T.M') then begin
            if Log.Act() in [1, 2, 3] then begin
                Rec.SetRange(V, 'a');
                if Log.Act() in [1, 2] then
                    Rec.FilterGroup(2);
                Rec.SetRange(V, 'b');
                if Log.Act() = 2 then
                    Rec.FilterGroup(0);
            end;
            Log.Add('X=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()) + ' XV=' + xRec.GetFilter(V) + ' R=' + Rec.GetFilters() + ' RG=' + Format(Rec.FilterGroup()) + ' RV=' + Rec.GetFilter(V));
            if Log.Act() in [1, 4] then begin
                Rec.FilterGroup(0);
                Log.Add('X0=' + xRec.GetFilters() + ' XG=' + Format(xRec.FilterGroup()) + ' XV=' + xRec.GetFilter(V) + ' R=' + Rec.GetFilters() + ' RG=' + Format(Rec.FilterGroup()) + ' RV=' + Rec.GetFilter(V));
            end;
            Log.Add('P=' + ProcX());
        end;
    end;

    trigger OnDelete()
    begin
        if Log.XwAt('T.D') then begin
            xRec.SetRange(V, 'x');
            Log.Add('W x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            Rec.SetRange(V, 'b');
            Log.Add('B x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            xRec.MarkedOnly(true);
            Log.Add('M x=' + Format(xRec.MarkedOnly()) + ' r=' + Format(Rec.MarkedOnly()));
        end;
        if Log.FltAt('T.D') then begin
            Rec.SetRange(V, 'a');
            Log.Add('F1=' + xRec.GetFilters());
            case Log.Act() of
                7:
                    Rec.FilterGroup(2);
                else
                    Rec.SetCurrentKey(V);
            end;
            Rec.SetRange(V, 'b');
            Log.Add('F2=' + xRec.GetFilters());
            if Log.Act() = 7 then begin
                Log.Add('R2=' + Rec.GetFilters());
                Log.Add('G2 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
                Rec.FilterGroup(0);
                Log.Add('F0=' + xRec.GetFilters());
                Log.Add('R0=' + Rec.GetFilters());
                Log.Add('G0 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
            end;
            Log.Add('X=' + xRec.K + '/' + xRec.V);
            Log.Add('P=' + ProcX());
        end;
    end;

    procedure ProcX(): Text
    begin
        exit(xRec.K + '/' + xRec.V + ' ' + xRec.GetFilters());
    end;
}

table 52931 "RV4 Quiet"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
        key(VKey; V) { }
    }

    var
        Log: Codeunit "RV4 Log";

    trigger OnInsert()
    begin
        if Log.XwAt('T.I') then begin
            xRec.SetRange(V, 'x');
            Log.Add('W x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            Rec.SetRange(V, 'b');
            Log.Add('B x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            xRec.MarkedOnly(true);
            Log.Add('M x=' + Format(xRec.MarkedOnly()) + ' r=' + Format(Rec.MarkedOnly()));
        end;
        if Log.FltAt('T.I') then begin
            Rec.SetRange(V, 'a');
            Log.Add('F1=' + xRec.GetFilters());
            case Log.Act() of
                7:
                    Rec.FilterGroup(2);
                else
                    Rec.SetCurrentKey(V);
            end;
            Rec.SetRange(V, 'b');
            Log.Add('F2=' + xRec.GetFilters());
            if Log.Act() = 7 then begin
                Log.Add('R2=' + Rec.GetFilters());
                Log.Add('G2 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
                Rec.FilterGroup(0);
                Log.Add('F0=' + xRec.GetFilters());
                Log.Add('R0=' + Rec.GetFilters());
                Log.Add('G0 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
            end;
            Log.Add('X=' + xRec.K + '/' + xRec.V);
            Log.Add('P=' + ProcX());
        end;
    end;

    trigger OnDelete()
    begin
        if Log.XwAt('T.D') then begin
            xRec.SetRange(V, 'x');
            Log.Add('W x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            Rec.SetRange(V, 'b');
            Log.Add('B x=' + xRec.GetFilters() + ' r=' + Rec.GetFilters());
            xRec.MarkedOnly(true);
            Log.Add('M x=' + Format(xRec.MarkedOnly()) + ' r=' + Format(Rec.MarkedOnly()));
        end;
        if Log.FltAt('T.D') then begin
            Rec.SetRange(V, 'a');
            Log.Add('F1=' + xRec.GetFilters());
            case Log.Act() of
                7:
                    Rec.FilterGroup(2);
                else
                    Rec.SetCurrentKey(V);
            end;
            Rec.SetRange(V, 'b');
            Log.Add('F2=' + xRec.GetFilters());
            if Log.Act() = 7 then begin
                Log.Add('R2=' + Rec.GetFilters());
                Log.Add('G2 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
                Rec.FilterGroup(0);
                Log.Add('F0=' + xRec.GetFilters());
                Log.Add('R0=' + Rec.GetFilters());
                Log.Add('G0 x=' + Format(xRec.FilterGroup()) + ' r=' + Format(Rec.FilterGroup()));
            end;
            Log.Add('X=' + xRec.K + '/' + xRec.V);
            Log.Add('P=' + ProcX());
        end;
    end;

    procedure ProcX(): Text
    begin
        exit(xRec.K + '/' + xRec.V + ' ' + xRec.GetFilters());
    end;
}

tableextension 52932 "RV4 Quiet Ext1" extends "RV4 Quiet"
{
    fields
    {
        field(52932; Q1; Integer) { }
    }
}

tableextension 52933 "RV4 Quiet Ext2" extends "RV4 Quiet"
{
    fields
    {
        field(52933; Q2; Integer) { }
    }
}

tableextension 52934 "RV4 Quiet Ext3" extends "RV4 Quiet"
{
    fields
    {
        field(52934; Q3; Integer) { }
    }
}

tableextension 52935 "RV4 Quiet Ext4" extends "RV4 Quiet"
{
    fields
    {
        field(52935; Q4; Integer) { }
    }
}

tableextension 52936 "RV4 Quiet Ext5" extends "RV4 Quiet"
{
    fields
    {
        field(52936; Q5; Integer) { }
    }
}

codeunit 52937 "RV4 Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        M: Text;
        P: Text;
        A: Integer;

    procedure Reset(NewMode: Text; NewPos: Text; NewAct: Integer)
    begin
        Lines := '';
        M := NewMode;
        P := NewPos;
        A := NewAct;
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ; ';
        Lines += Line;
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;

    procedure FltAt(Where: Text): Boolean
    begin
        exit((M = 'flt') and (P = Where));
    end;

    procedure FgAt(Where: Text): Boolean
    begin
        exit((M = 'fg') and (P = Where));
    end;

    procedure XwAt(Where: Text): Boolean
    begin
        exit((M = 'xw') and (P = Where));
    end;

    procedure XrAt(Where: Text): Boolean
    begin
        exit((M = 'xr') and (P = Where));
    end;

    procedure Act(): Integer
    begin
        exit(A);
    end;
}
