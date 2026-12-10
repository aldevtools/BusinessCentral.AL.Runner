// App P: the smaller app id, the later publisher name ("Zeta Neighbor").
tableextension 50650 "NB XCO P Ext" extends "NB XCO Line"
{
    fields
    {
        modify(Qty)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB XCO Log";
            begin
                Log.Add('P.BV');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB XCO Log";
            begin
                Log.Add('P.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB XCO Log";
    begin
        Log.Add('P.BI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB XCO Log";
    begin
        Log.Add('P.AD');
    end;
}
