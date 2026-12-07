// Neighbor objects of XApp B: the table extension and reader of the probe of corpus PR 1949 with own ids, and the neighbor extensions.
tableextension 52110 "XB XIF Line Ext" extends "XA XIF Line"
{
    trigger OnInsert()
    begin
        LogTrigger('B.I');
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA XIF Log";
        Reader: Codeunit "XB XIF Reader";
    begin
        Log.Add(Tag + ' r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra +
            ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra +
            ' v=' + Reader.ReadByValue(xRec));
    end;
}

codeunit 52111 "XB XIF Reader"
{
    procedure ReadByValue(XRecByValue: Record "XA XIF Line"): Text
    begin
        exit(Format(XRecByValue."Entry No.") + '|' + XRecByValue.Kind + '|' + XRecByValue.Plain + '|' + XRecByValue."No." + '|' +
            XRecByValue.Description + '|' + XRecByValue.Extra);
    end;
}

tableextension 52112 "XB NFO Line2 Ext" extends "XA NFO Line2"
{
    trigger OnInsert()
    var
        Tmp: Record "XA NFO Line2";
        Log: Codeunit "XA XIF Log";
    begin
        if Kind = 'W' then begin
            Tmp := Rec;
            Rec := Tmp;
            exit;
        end;
        Log.Add('B.I r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description + ' f=' + xRec.GetFilters() + ' c=' + Format(xRec.Count()));
    end;

    trigger OnModify()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.M r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;

    trigger OnRename()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.R r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;
}

tableextension 52113 "XB NFO Line3 Ext" extends "XA NFO Line3"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.I r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.D r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;
}
