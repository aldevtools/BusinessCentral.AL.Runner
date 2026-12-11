// Neighbor objects of runner PR 10478 fix round 1: the table extension of the probe "LT XWR Tests" (all six insert and delete
// triggers log Rec and xRec), and the same on the second table with an OnModify trigger for the Modify(true) row.

tableextension 52160 "XB NR1 Line Ext" extends "XA NR1 Line"
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
        ActOfMode('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
        ActOfMode('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NR1 Log";
        Reader: Codeunit "XB NR1 Reader";
    begin
        Log.Add(Tag + ' r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
            ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux +
            ' v=' + Reader.ReadByValue(xRec));
    end;

    local procedure ActOfMode(Tag: Text)
    var
        Log: Codeunit "XA NR1 Log";
    begin
        case Log.Mode() of
            'PROC':
                Log.Add(Tag + ' proc=' + Rec.ReadX());
            'LPROC':
                Log.Add(Tag + ' lproc=' + ReadXUnqualified());
            'VAL':
                Validate(Aux, 'A1');
            'FILT':
                begin
                    SetRange(Description, 'F');
                    Log.Add(Tag + ' set rf=' + GetFilters() + ' xf=' + xRec.GetFilters());
                    SetRange(Description);
                    Log.Add(Tag + ' unset rf=' + GetFilters() + ' xf=' + xRec.GetFilters());
                end;
            'MOD':
                if Tag = 'B.D' then
                    Modify(true);
        end;
    end;

    local procedure ReadXUnqualified(): Text
    begin
        exit(ReadX());
    end;
}

tableextension 52162 "XB NR1 Line M Ext" extends "XA NR1 Line M"
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
        ActOfMode('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
        ActOfMode('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
    end;

    trigger OnModify()
    begin
        LogTrigger('B.M');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NR1 Log";
        Reader: Codeunit "XB NR1 Reader";
    begin
        Log.Add(Tag + ' r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
            ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux +
            ' v=' + Reader.ReadMByValue(xRec));
    end;

    local procedure ActOfMode(Tag: Text)
    var
        Log: Codeunit "XA NR1 Log";
    begin
        case Log.Mode() of
            'PROC':
                Log.Add(Tag + ' proc=' + Rec.ReadX());
            'LPROC':
                Log.Add(Tag + ' lproc=' + ReadXUnqualified());
            'VAL':
                Validate(Aux, 'A1');
            'FILT':
                begin
                    SetRange(Description, 'F');
                    Log.Add(Tag + ' set rf=' + GetFilters() + ' xf=' + xRec.GetFilters());
                    SetRange(Description);
                    Log.Add(Tag + ' unset rf=' + GetFilters() + ' xf=' + xRec.GetFilters());
                end;
            'MOD':
                if Tag = 'B.D' then
                    Modify(true);
        end;
    end;

    local procedure ReadXUnqualified(): Text
    begin
        exit(ReadX());
    end;
}

codeunit 52161 "XB NR1 Reader"
{
    procedure ReadByValue(X: Record "XA NR1 Line"): Text
    begin
        exit(Format(X."Entry No.") + '|' + X.Kind + '|' + X.Plain + '|' + X."No." + '|' + X.Description + '|' + X.Extra + '|' + X.Aux);
    end;

    procedure ReadMByValue(X: Record "XA NR1 Line M"): Text
    begin
        exit(Format(X."Entry No.") + '|' + X.Kind + '|' + X.Plain + '|' + X."No." + '|' + X.Description + '|' + X.Extra + '|' + X.Aux);
    end;
}
