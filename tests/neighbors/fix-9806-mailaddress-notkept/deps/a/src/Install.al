dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddrNk MA A") { }
    }
}

table 54240 "FP MailAddrNk TA"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54241 "FP MailAddrNk A Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddrNk TA";
        Addr: DotNet "FP MailAddrNk MA A";
        Other: DotNet "FP MailAddrNk MA A";
    begin
        Addr := Addr.MailAddress('john.doe@example.com');
        Other := Other.MailAddress('john.doe@example.com');
        if Addr.Equals(Other) then
            Row.Value := 'equal'
        else
            Row.Value := 'different';
        Row.Code := 'A';
        Row.Insert();
    end;
}
