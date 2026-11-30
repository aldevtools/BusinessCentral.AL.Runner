dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddr MA A") { }
    }
}

table 54200 "FP MailAddr TA"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54201 "FP MailAddr A Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddr TA";
        Email: Text;
    begin
        Email := 'john.doe@example.com';
        if ConvertEmailAddress(Email) then
            Row.Value := Email
        else
            Row.Value := 'failed';
        Row.Code := 'A';
        Row.Insert();
    end;

    [TryFunction]
    local procedure ConvertEmailAddress(var EmailAddress: Text)
    var
        MailAddress: DotNet "FP MailAddr MA A";
    begin
        MailAddress := MailAddress.MailAddress(EmailAddress);
        EmailAddress := MailAddress.Address;
    end;
}
