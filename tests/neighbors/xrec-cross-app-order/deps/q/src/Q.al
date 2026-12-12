// App Q: the larger app id, the earlier publisher name ("Alpha Neighbor").
tableextension 50700 "NB XCO Q Ext" extends "NB XCO Line"
{
    fields
    {
        modify(Qty)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB XCO Log";
            begin
                Log.Add('Q.BV');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB XCO Log";
            begin
                Log.Add('Q.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB XCO Log";
    begin
        Log.Add('Q.BI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB XCO Log";
    begin
        Log.Add('Q.AD');
    end;
}
