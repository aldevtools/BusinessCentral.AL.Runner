table 69712 "CMFK R7F D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69711 "CMFK R7F D1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK R7F D1 Log";
        RecRef: RecordRef;
    begin
        // The same tie as review-r7-tie-two; the unmeasured column is read through FieldRef.Value and TestField.
        M.Get(69711);
        M.TestField(SingleInstance, false);
        RecRef.GetTable(M);
        Log."Code" := 'TT';
        Log.Value := Format(RecRef.Field(M.FieldNo(TestType)).Value);
        if Log.Insert() then;
    end;
}
