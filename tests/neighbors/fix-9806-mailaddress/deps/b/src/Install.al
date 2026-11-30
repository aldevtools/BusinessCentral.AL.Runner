dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddr MA B") { }
    }
}

table 54210 "FP MailAddr TB"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54211 "FP MailAddr B Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddr TB";
        Addr: DotNet "FP MailAddr MA B";
    begin
        Addr := Addr.MailAddress('John Doe <john.doe@example.com>');
        Row.Value := Addr.Address + '|' + Addr.DisplayName + '|' + Addr.User + '|' + Addr.Host + '|' + Addr.ToString();
        Row.Code := 'B';
        Row.Insert();
    end;
}
