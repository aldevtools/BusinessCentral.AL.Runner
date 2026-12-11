// Neighbor objects of runner PR 10478 review round 2: the table extension of the probe "LT XWR Tests" (all six insert and delete
// triggers log Rec and xRec), and the same on the second table with an OnModify trigger for the Modify(true) row.

tableextension 52160 "XB NR2 Line Ext" extends "XA NR2 Line"
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
        ActOfMode('B.BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
        ActOfMode('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
        ActOfMode('B.AI');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
        ActOfMode('B.BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
        ActOfMode('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
        ActOfMode('B.AD');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NR2 Log";
        Reader: Codeunit "XB NR2 Reader";
    begin
        Log.Add(Tag + ' r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
            ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux +
            ' v=' + Reader.ReadByValue(xRec));
    end;

    local procedure ActOfMode(Tag: Text)
    var
        Log: Codeunit "XA NR2 Log";
        Mode: Text;
        At: Integer;
    begin
        Mode := Log.Mode();
        At := StrPos(Mode, '@');
        if At = 0 then begin
            if not (Tag in ['B.I', 'B.D']) then
                exit;
        end else begin
            if CopyStr(Mode, At + 1) <> Tag then
                exit;
            Mode := CopyStr(Mode, 1, At - 1);
        end;
        case Mode of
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

tableextension 52162 "XB NR2 Line M Ext" extends "XA NR2 Line M"
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
        ActOfMode('B.BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
        ActOfMode('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
        ActOfMode('B.AI');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
        ActOfMode('B.BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
        ActOfMode('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
        ActOfMode('B.AD');
    end;

    trigger OnModify()
    begin
        LogTrigger('B.M');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NR2 Log";
        Reader: Codeunit "XB NR2 Reader";
    begin
        Log.Add(Tag + ' r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
            ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux +
            ' v=' + Reader.ReadMByValue(xRec));
    end;

    local procedure ActOfMode(Tag: Text)
    var
        Log: Codeunit "XA NR2 Log";
        Mode: Text;
        At: Integer;
    begin
        Mode := Log.Mode();
        At := StrPos(Mode, '@');
        if At = 0 then begin
            if not (Tag in ['B.I', 'B.D']) then
                exit;
        end else begin
            if CopyStr(Mode, At + 1) <> Tag then
                exit;
            Mode := CopyStr(Mode, 1, At - 1);
        end;
        case Mode of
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

codeunit 52161 "XB NR2 Reader"
{
    procedure ReadByValue(X: Record "XA NR2 Line"): Text
    begin
        exit(Format(X."Entry No.") + '|' + X.Kind + '|' + X.Plain + '|' + X."No." + '|' + X.Description + '|' + X.Extra + '|' + X.Aux);
    end;

    procedure ReadMByValue(X: Record "XA NR2 Line M"): Text
    begin
        exit(Format(X."Entry No.") + '|' + X.Kind + '|' + X.Plain + '|' + X."No." + '|' + X.Description + '|' + X.Extra + '|' + X.Aux);
    end;
}
