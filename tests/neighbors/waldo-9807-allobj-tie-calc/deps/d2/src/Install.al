table 68322 "AOK D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 68324 "AOK D2 Src"
{
    fields
    {
        field(1; CuId; Integer) { }
        field(2; CuName; Text[30]) { FieldClass = FlowField; CalcFormula = lookup(AllObjWithCaption."Object Name" where("Object Type" = const(Codeunit), "Object ID" = field(CuId))); }
    }
    keys { key(PK; CuId) { Clustered = true; } }
}

codeunit 68321 "AOK D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOK D2 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOK D2 Read";
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, 68322);
        Put('V', O."Object Name");
    end;
}

codeunit 68323 "AOK D2 Read"
{
}
