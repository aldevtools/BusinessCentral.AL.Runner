tableextension 52690 "NB BLK E Ext" extends "NB BLK Bulk"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BLK Log";
    begin
        Log.Add('E.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
}
