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
        M2: Record "CodeUnit Metadata";
        Log: Record "CMFK R7 D1 Log";
    begin
        // Codeunit 69621 is D2's install codeunit; D2 has no dependency path to D1. Corpus PR 1752: each install sees the
        // other's row only when the other app was installed first, so the logged value depends on the install order.
        Log.Value := Format(M2.Get(69621));
        Log."Code" := 'TT';
        if Log.Insert() then;
    end;
}
