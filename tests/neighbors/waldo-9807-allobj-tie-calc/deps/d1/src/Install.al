table 68312 "AOK D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 68314 "AOK D1 Src"
{
    fields
    {
        field(1; CuId; Integer) { }
        field(2; CuName; Text[30]) { FieldClass = FlowField; CalcFormula = lookup(AllObjWithCaption."Object Name" where("Object Type" = const(Codeunit), "Object ID" = field(CuId))); }
    }
    keys { key(PK; CuId) { Clustered = true; } }
}

codeunit 68311 "AOK D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOK D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOK D1 Read";
        S: Record "AOK D1 Src";
    begin
        S.CuId := 68313;
        S.CalcFields(CuName);
        Put('V', S.CuName);
    end;
}

codeunit 68313 "AOK D1 Read"
{
}
