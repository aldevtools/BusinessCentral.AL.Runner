// The extension's own OnModify and the table's OnModify hand their xRec to a table procedure that copies it by value: the cells of
// corpus PR 2360 run the sinks from the table's own trigger and from an extension's OnBefore and OnAfter trigger, not from the
// extension's own On<Op> trigger.
table 51791 "NXV Ext Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXV Log";

    trigger OnModify()
    begin
        if Log.Mode() = 'own' then
            Rec.PCopyOut(xRec);
    end;

    procedure PCopyOut(var X: Record "NXV Ext Row")
    begin
        X.V := 'xch';
        Log.Add('c x=' + CopyOf(xRec));
    end;

    local procedure CopyOf(R: Record "NXV Ext Row"): Text
    begin
        exit(R.V);
    end;
}

tableextension 51791 "NXV Ext Row Ext" extends "NXV Ext Row"
{
    var
        Log: Codeunit "NXV Log";

    trigger OnModify()
    begin
        if Log.Mode() = 'ext' then
            Rec.PCopyOut(xRec);
    end;
}
