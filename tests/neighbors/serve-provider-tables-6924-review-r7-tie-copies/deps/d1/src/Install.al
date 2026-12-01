table 69612 "CMFK R7 D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69611 "CMFK R7 D1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        M2: Record "CodeUnit Metadata";
        M3: Record "CodeUnit Metadata";
    begin
        // D2 has no dependency path to D1. Each shape copies or keeps the row of D1's own install codeunit and reads its
        // TestType, a column corpus PR 1752 measures as the test session's in every install session.
        M.Get(69611);
        M2 := M;
        Put('ASSIGN', Format(M2.TestType));
        M3.TransferFields(M);
        Put('TRANSFER', Format(M3.TestType));
        Put('BYVALTEMP', ByValTemp(M));
        M.ID := 69612;
        Put('KEYCHG', Format(M.TestType));
    end;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    local procedure ByValTemp(X: Record "CodeUnit Metadata" temporary): Text
    begin
        exit(Format(X.TestType));
    end;
}
