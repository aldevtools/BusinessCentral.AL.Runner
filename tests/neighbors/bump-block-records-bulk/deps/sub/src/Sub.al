codeunit 52590 "NB BLK Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB BLK Bulk", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "NB BLK Bulk"; var xRec: Record "NB BLK Bulk"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB BLK Log";
    begin
        Log.Add('SUB.BM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
        Rec.Note := CopyStr('rk=' + Rec.CurrentKey + '|xk=' + xRec.CurrentKey, 1, 80);
    end;
}
