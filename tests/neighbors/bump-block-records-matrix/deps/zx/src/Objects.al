// Fixture of tests/al-language/table-objects/extensions/cross-app-order (cross-app table extension order probe, runner PR 10793).

tableextension 65110 "LT TX K0 ZX Ext" extends "LT TX K0"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnModify()
    begin
        Log.Add('ZX.M');
    end;
}

tableextension 65115 "LT TX K2 ZX Ext" extends "LT TX K2"
{
    fields
    {
        field(65115; "ZX Flag"; Boolean) { }
    }
}

tableextension 65118 "LT TX K3 ZX Ext" extends "LT TX K3"
{
    fields
    {
        modify(Name)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ZX.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnInsert()
    begin
        Log.Add('ZX.I');
    end;
}

tableextension 65121 "LT TX K4 ZX Ext" extends "LT TX K4"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeModify()
    begin
        Log.Add('ZX.BM');
    end;
}

tableextension 65124 "LT TX K5 ZX Ext" extends "LT TX K5"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnAfterRename()
    begin
        Log.Add('ZX.AR');
    end;
}

tableextension 65134 "LT TX K8 ZX Ext" extends "LT TX K8"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('ZX.BV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
}
