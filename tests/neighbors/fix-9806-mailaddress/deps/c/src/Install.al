dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddr MA C") { }
    }
}

table 54220 "FP MailAddr TC"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54221 "FP MailAddr C Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddr TC";
        Addr: DotNet "FP MailAddr MA C";
    begin
        Addr := Addr.MailAddress('jane@example.org', 'Jane');
        Row.Value := Addr.Address + '|' + Addr.DisplayName + '|' + Addr.User + '|' + Addr.Host;
        Row.Code := 'C';
        Row.Insert();
    end;
}
