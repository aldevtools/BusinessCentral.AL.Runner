dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddr MA D") { }
    }
}

table 54230 "FP MailAddr TD"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54231 "FP MailAddr D Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddr TD";
        Email: Text;
    begin
        Email := 'not-an-address';
        if ConvertEmailAddress(Email) then
            Row.Value := Email
        else
            Row.Value := 'invalid';
        Row.Code := 'D';
        Row.Insert();
    end;

    [TryFunction]
    local procedure ConvertEmailAddress(var EmailAddress: Text)
    var
        MailAddress: DotNet "FP MailAddr MA D";
    begin
        MailAddress := MailAddress.MailAddress(EmailAddress);
        EmailAddress := MailAddress.Address;
    end;
}
