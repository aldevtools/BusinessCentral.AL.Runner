table 50350 "ICD Shared"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50351 "ICD Own"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
        field(4; At; DateTime) { }
    }
    keys { key(PK; Id) { } }
}
codeunit 50352 "ICD Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Shared: Record "ICD Shared";
        Own: Record "ICD Own";
    begin
        Shared.Id := 100;
        Shared.Insert();
        Own.Id := 1;
        Own.At := CurrentDateTime();
        Own.Insert();
        Own.Id := 2;
        Own.At := CurrentDateTime();
        Own.Insert();
    end;
}
