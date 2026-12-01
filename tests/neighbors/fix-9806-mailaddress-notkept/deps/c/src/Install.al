dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddrNk MA C") { }
    }
}

table 54260 "FP MailAddrNk TC"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54261 "FP MailAddrNk C Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddrNk TC";
        Addr: DotNet "FP MailAddrNk MA C";
    begin
        Addr := Addr.MailAddress('john.doe@example.com');
        Row.Value := Format(Addr.GetType().FullName);
        Row.Code := 'C';
        Row.Insert();
    end;
}
