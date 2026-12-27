// Extensions of another app's page (al-runner issue 6924). local object: they are the measured difference.

pageextension 50110 "LT WR3 XA Ext" extends "LT XA WR3 Ext"
{
    layout
    {
        modify(OrderNoFld)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "LT XA WR3 Log";
            begin
                Log.Add('x:' + Rec.Tag);
            end;
        }
    }
}

pageextension 50111 "LT WR3 XA ExtF" extends "LT XA WR3 ExtF"
{
    layout
    {
        modify(OrderNoFld)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "LT XA WR3 Log";
            begin
                Log.Add('x:' + Rec.Tag);
                Rec.SetRange("Line No.", 20000, 30000);
            end;
        }
    }
}

