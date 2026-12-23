// Fixture of tests/al-language/table-objects/extensions/cross-app-order (cross-app table extension order probe, runner PR 10793).

tableextension 65126 "LT TX K6 MS Ext" extends "LT TX K6"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('MS.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('MS.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('MS.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('MS.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('MS.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('MS.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('MS.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('MS.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('MS.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('MS.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('MS.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('MS.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('MS.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('MS.AR');
    end;
}
